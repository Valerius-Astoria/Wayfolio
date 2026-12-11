import AuthenticationServices
import CryptoKit
import DataConnectGenerated
import FirebaseAuth
import FirebaseCore
import FirebaseDataConnect
import GoogleSignIn
import Observation
import SwiftData
import SwiftUI

/// Which screen stands between launch and the map.
enum AuthGate: Equatable {
    case loading
    case signedOut
    case verifyEmail
    case setupProfile
    case ready
    case unavailable(String)
}

/// The signed-in Firebase user, and whether their username has been saved.
@MainActor
@Observable
final class AuthSession {
    private(set) var account: FirebaseAuth.User?
    private(set) var phase: AuthGate = .loading
    private var modelContext: ModelContext?
    private var listener: AuthStateDidChangeListenerHandle?
    private var refreshTask: Task<Void, Never>?

    var email: String { account?.email ?? "" }
    var uid: String? { account?.uid }

    func start(in context: ModelContext) {
        modelContext = context
        guard listener == nil else { return }
        listener = Auth.auth().addStateDidChangeListener { _, user in
            Task { @MainActor in
                self.account = user
                self.refresh()
            }
        }
    }

    func refresh() {
        refreshTask?.cancel()
        refreshTask = Task { await self.resolve() }
    }

    func signOut() {
        try? Auth.auth().signOut()
        GIDSignIn.sharedInstance.signOut()
    }

    func createAccount(email: String, password: String) async throws {
        let result = try await Auth.auth().createUser(withEmail: email, password: password)
        try await result.user.sendEmailVerification()
    }

    func signIn(email: String, password: String) async throws {
        try await Auth.auth().signIn(withEmail: email, password: password)
    }

    /// Sends a password reset message. Enumeration protection hides whether the address exists,
    /// so a missing account is treated the same as a successful send.
    func sendPasswordReset(to email: String) async throws {
        let address = EmailAddress.normalized(email)
        guard EmailAddress.isValid(address) else {
            throw AuthFlowError.message("Enter a valid email address.")
        }
        do {
            try await Auth.auth().sendPasswordReset(withEmail: address, actionCodeSettings: nil)
        } catch {
            if Self.isUnknownAccount(error) { return }
            throw AuthFlowError.message(Self.passwordResetMessage(error))
        }
    }

    func resendVerification() async throws {
        guard let account = Auth.auth().currentUser else { return }
        try await account.sendEmailVerification()
    }

    func reloadAccount() async throws {
        try await Auth.auth().currentUser?.reload()
        account = Auth.auth().currentUser
        await resolve()
    }

    func signInWithGoogle() async throws {
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            throw AuthFlowError.message("Google sign-in is not configured yet.")
        }
        guard let presenter = UIApplication.topViewController() else {
            throw AuthFlowError.message("Google sign-in could not be presented.")
        }
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenter)
        guard let idToken = result.user.idToken?.tokenString else {
            throw AuthFlowError.message("Google did not return a sign-in token.")
        }
        let credential = GoogleAuthProvider.credential(
            withIDToken: idToken,
            accessToken: result.user.accessToken.tokenString
        )
        try await Auth.auth().signIn(with: credential)
    }

    func signInWithApple(authorization: ASAuthorization, nonce: String) async throws {
        guard let apple = authorization.credential as? ASAuthorizationAppleIDCredential,
              let tokenData = apple.identityToken,
              let token = String(data: tokenData, encoding: .utf8) else {
            throw AuthFlowError.message("Apple did not return a sign-in token.")
        }
        let credential = OAuthProvider.appleCredential(
            withIDToken: token,
            rawNonce: nonce,
            fullName: apple.fullName
        )
        try await Auth.auth().signIn(with: credential)
    }

    func saveProfile(username: String, nickname: String) async throws {
        guard let context = modelContext else { return }
        let username = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let nickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !username.isEmpty, !nickname.isEmpty else {
            throw AuthFlowError.message("Enter a username and a nickname.")
        }
        guard username.count <= 50, nickname.count <= 50 else {
            throw AuthFlowError.message("Use 50 characters or fewer.")
        }
        do {
            _ = try await DataConnect.exampleConnector.initializeUserMutation.execute(
                username: username,
                nickname: nickname
            )
        } catch {
            throw AuthFlowError.message(Self.profileErrorMessage(error))
        }
        let result = try await DataConnect.exampleConnector.getMyProfileQuery.execute()
        guard let profile = result.data?.user, let uid = Auth.auth().currentUser?.uid else {
            throw AuthFlowError.message("Could not load your profile.")
        }
        User.adopt(
            uid: uid,
            username: profile.username,
            nickname: profile.nickname,
            motto: profile.motto,
            intro: profile.intro,
            in: context
        )
        phase = .ready
    }

    private func resolve() async {
        guard let account = Auth.auth().currentUser else {
            phase = .signedOut
            return
        }
        self.account = account
        let usesPassword = account.providerData.contains { $0.providerID == EmailAuthProviderID }
        if usesPassword && !account.isEmailVerified {
            phase = .verifyEmail
            return
        }
        guard let context = modelContext else {
            phase = .loading
            return
        }
        do {
            let result = try await DataConnect.exampleConnector.getMyProfileQuery.execute()
            guard let profile = result.data?.user else {
                phase = .setupProfile
                return
            }
            User.adopt(
                uid: account.uid,
                username: profile.username,
                nickname: profile.nickname,
                motto: profile.motto,
                intro: profile.intro,
                in: context
            )
            phase = .ready
        } catch {
            if User.signedIn(in: context) != nil {
                phase = .ready
            } else {
                phase = .unavailable(error.localizedDescription)
            }
        }
    }

    private static func isUnknownAccount(_ error: Error) -> Bool {
        let nsError = error as NSError
        return nsError.domain == AuthErrorDomain && AuthErrorCode(rawValue: nsError.code) == .userNotFound
    }

    private static func passwordResetMessage(_ error: Error) -> String {
        let nsError = error as NSError
        guard nsError.domain == AuthErrorDomain, let code = AuthErrorCode(rawValue: nsError.code) else {
            return error.localizedDescription
        }
        switch code {
        case .invalidEmail, .invalidRecipientEmail, .missingEmail:
            return "Enter a valid email address."
        case .invalidSender, .invalidMessagePayload:
            return "Password reset email is not configured yet."
        case .networkError:
            return "Check your connection and try again."
        case .tooManyRequests:
            return "Too many attempts. Try again later."
        default:
            return error.localizedDescription
        }
    }

    private static func profileErrorMessage(_ error: Error) -> String {
        let text = error.localizedDescription
        if text.localizedCaseInsensitiveContains("unique") {
            return "That username is already taken."
        }
        if text.localizedCaseInsensitiveContains("blank") {
            return "Enter a username and a nickname."
        }
        return text
    }
}

/// Shared email check for sign-in, account creation, and password reset.
enum EmailAddress {
    static func normalized(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func isValid(_ raw: String) -> Bool {
        let address = normalized(raw)
        let parts = address.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return false }
        let local = parts[0]
        let domain = parts[1]
        guard !local.isEmpty, !domain.isEmpty else { return false }
        guard address.count <= 254, local.count <= 64, domain.count <= 255 else { return false }
        guard domain.contains("."), !domain.hasPrefix("."), !domain.hasSuffix("."), !domain.contains("..") else {
            return false
        }
        let localCharacters = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._%+-")
        let domainCharacters = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.-")
        guard local.unicodeScalars.allSatisfy(localCharacters.contains) else { return false }
        guard domain.unicodeScalars.allSatisfy(domainCharacters.contains) else { return false }
        guard let tld = domain.split(separator: ".").last, tld.count >= 2 else { return false }
        return tld.allSatisfy(\.isLetter)
    }

    /// Explains the current address. A partial local part stays quiet until the field is left or an `@` is typed.
    static func issue(in raw: String, isFocused: Bool, didFinishEditing: Bool) -> String? {
        let address = normalized(raw)
        if address.isEmpty {
            return didFinishEditing && !isFocused ? "Enter an email address." : nil
        }
        if isValid(address) { return nil }
        if isFocused && !address.contains("@") { return nil }
        return "Enter a valid email address."
    }
}

enum AuthFlowError: LocalizedError {
    case message(String)

    var errorDescription: String? {
        switch self {
        case .message(let message): message
        }
    }
}

extension UIApplication {
    static func topViewController() -> UIViewController? {
        let root = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }?
            .rootViewController
        var controller = root
        while let presented = controller?.presentedViewController {
            controller = presented
        }
        return controller
    }
}

enum AppleSignInNonce {
    static func random(length: Int = 32) -> String {
        let characters = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        result.reserveCapacity(length)
        while result.count < length {
            var byte: UInt8 = 0
            guard SecRandomCopyBytes(kSecRandomDefault, 1, &byte) == errSecSuccess else { continue }
            if byte < characters.count {
                result.append(characters[Int(byte)])
            }
        }
        return result
    }

    static func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }
}
