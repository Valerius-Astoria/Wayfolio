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
