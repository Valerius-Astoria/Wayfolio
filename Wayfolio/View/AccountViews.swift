//
//  AccountViews.swift
//  Wayfolio
//

import AuthenticationServices
import CryptoKit
import SwiftUI

/// An account action started from the profile list.
enum AccountRequest {
    case logOut, delete
}

/// Log Out and Delete Account, at the bottom of the profile when signed in.
struct AccountSection: View {
    @Binding var request: AccountRequest?
    /// The action in progress, which shows its spinner and disables both rows.
    let busy: AccountRequest?

    var body: some View {
        Section("Account") {
            row("Log Out", for: .logOut)
            row("Delete Account", for: .delete)
        }
        .disabled(busy != nil)
    }

    /// The spinner always takes its space, so the row doesn't shift when it appears.
    private func row(_ title: LocalizedStringKey, for action: AccountRequest) -> some View {
        Button(role: .destructive) { request = action } label: {
            HStack {
                Text(title)
                Spacer()
                ProgressView()
                    .opacity(busy == action ? 1 : 0)
                    .accessibilityHidden(busy != action)
            }
        }
    }
}

/// The authentication screens and account prompts, attached to the root of `UserView`.
///
/// A presentation attached to a lazy list row is torn down with the row, and takes the
/// profile sheet with it. That's why none of these live in `AccountSection`.
struct AccountFlows: ViewModifier {
    @Environment(SyncEngine.self) private var sync: SyncEngine?
    @Environment(MapModel.self) private var mapModel
    @Binding var isAuthenticating: Bool
    @Binding var request: AccountRequest?
    @Binding var busy: AccountRequest?
    @State private var isConfirmingLogOut = false
    @State private var isConfirmingDiscard = false
    @State private var isConfirmingDeletion = false
    @State private var isEnteringPassword = false
    @State private var isConfirmingWithApple = false
    @State private var password = ""
    @State private var message: String?
    @State private var failedRequest: AccountRequest?

    func body(content: Content) -> some View {
        content
            .onChange(of: request) { _, request in
                switch request {
                case .logOut: isConfirmingLogOut = true
                case .delete: isConfirmingDeletion = true
                case nil: return
                }
                self.request = nil
            }
            .sheet(isPresented: $isAuthenticating) {
                AuthView()
            }
            .alert("Log Out?", isPresented: $isConfirmingLogOut) {
                Button("Cancel", role: .cancel) {}
                Button("Log Out", role: .destructive) { logOut(discarding: false) }
            } message: {
                Text("We’ll try to sync any pending changes before logging out.")
            }
            .alert("Unsynced Changes", isPresented: $isConfirmingDiscard) {
                Button("Cancel", role: .cancel) {}
                Button("Log Out Anyway", role: .destructive) { logOut(discarding: true) }
            } message: {
                Text("Some changes haven’t synced yet and will be lost if you log out now.")
            }
            .alert("Delete Account?", isPresented: $isConfirmingDeletion) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    if sync?.signInMethod == .apple {
                        isConfirmingWithApple = true
                    } else {
                        password = ""
                        isEnteringPassword = true
                    }
                }
            } message: {
                Text("Your account and all your data will be permanently deleted. Copies others added are kept. This can’t be undone.")
            }
            .alert("Confirm Your Password", isPresented: $isEnteringPassword) {
                SecureField("Password", text: $password)
                Button("Cancel", role: .cancel) {}
                Button("Delete Account", role: .destructive) { deleteAccount(.password(password)) }
            }
            .sheet(isPresented: $isConfirmingWithApple) {
                AppleReauthenticationView { proof in
                    isConfirmingWithApple = false
                    deleteAccount(proof)
                }
            }
            .alert(failedRequest == .logOut ? "Couldn’t Log Out" : "Couldn’t Delete Account",
                   isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(message ?? "")
            }
    }

    private func logOut(discarding: Bool) {
        guard let sync, busy == nil else { return }
        busy = .logOut
        Task {
            defer { busy = nil }
            // Account data is about to be deleted, so the map drops every reference to it first.
            do {
                let result = try await sync.signOut(discardingUnsyncedChanges: discarding) {
                    mapModel.resetForSignOut()
                }
                if result == .unsyncedChanges { isConfirmingDiscard = true }
            } catch {
                failedRequest = .logOut
                message = error.userMessage
            }
        }
    }

    private func deleteAccount(_ proof: SyncEngine.Reauthentication) {
        guard let sync, busy == nil else { return }
        busy = .delete
        Task {
            defer { busy = nil }
            do {
                try await sync.deleteAccount(proof) { mapModel.resetForSignOut() }
            } catch {
                failedRequest = .delete
                message = error.userMessage
            }
        }
    }
}

/// Sign up or log in with email and password, or with Apple. Opened from the profile and
/// from the publish prompt.
///
/// An email account must be verified before it is used, so after signing up, or logging in
/// to an unverified account, this screen shows the verification step. It closes once signed in.
struct AuthView: View {
    private enum Mode: Hashable { case signUp, logIn }
    /// The operation in flight, which shows the spinner and disables every control.
    private enum Pending { case email, apple, verify, resend }

    @Environment(SyncEngine.self) private var sync: SyncEngine?
    @Environment(\.dismiss) private var dismiss
    @State private var mode = Mode.signUp
    @State private var email = ""
    @State private var password = ""
    @State private var pending: Pending?
    @State private var errorText: String?
    @State private var nonce = ""

    private var isRecovering: Bool {
        if case .needsSignIn = sync?.account { true } else { false }
    }

    private var isSignUp: Bool { !isRecovering && mode == .signUp }
    private var isWorking: Bool { pending != nil || sync?.isChangingAccount == true }
    private var isOnline: Bool { sync?.isOnline == true }

    var body: some View {
        NavigationStack {
            Form {
                if case .unverified(let address) = sync?.account {
                    verification(address)
                } else {
                    credentials
                }
                if let errorText {
                    Text(errorText).foregroundStyle(.red)
                } else if !isOnline, !isWorking {
                    Text("We can’t connect to the server right now. Please consider switching to a different network.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(pending != nil)
                }
            }
        }
        .interactiveDismissDisabled(isWorking)
        .onChange(of: sync?.account) { _, account in
            if case .signedIn = account { dismiss() }
        }
    }

    private var title: LocalizedStringKey {
        if case .unverified = sync?.account { return "Verify Your Email" }
        return isSignUp ? "Sign Up" : "Log In"
    }

    @ViewBuilder
    private var credentials: some View {
        Section {
            if !isRecovering {
                Picker("Mode", selection: $mode) {
                    Text("Sign Up").tag(Mode.signUp)
                    Text("Log In").tag(Mode.logIn)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("auth.mode")
            }
            TextField("Email", text: $email)
                .accessibilityIdentifier("auth.email")
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            SecureField("Password", text: $password)
                .accessibilityIdentifier("auth.password")
                .textContentType(isSignUp ? .newPassword : .password)
        } footer: {
            if isSignUp {
                Text("We’ll email you a verification link.")
            }
        }
        .disabled(isWorking)

        Section {
            Button {
                if isSignUp {
                    run(.email) { try await sync?.register(email: email, password: password) }
                } else {
                    // An unverified account moves to the verification step, which explains itself.
                    run(.email, reportsUnverified: false) { try await sync?.signIn(email: email, password: password) }
                }
            } label: {
                label(isSignUp ? "Create Account" : "Log In", for: .email)
            }
            .accessibilityIdentifier("auth.submit")
            .disabled(isWorking || email.isEmpty || password.count < 6 || !isOnline)
        }

        Section {
            SignInWithAppleButton(isSignUp ? .signUp : .signIn) { request in
                nonce = AppleNonce.random()
                request.requestedScopes = [.fullName, .email]
                request.nonce = AppleNonce.sha256(nonce)
            } onCompletion: { result in
                handleApple(result)
            }
            .frame(height: 44)
            // The spinner replaces the button rather than covering its title.
            .opacity(pending == .apple ? 0 : 1)
            .overlay {
                if pending == .apple {
                    ProgressView()
                }
            }
            .disabled(isWorking || !isOnline)
        }
    }

    @ViewBuilder
    private func verification(_ address: String) -> some View {
        Section {
            Text("Open the verification link for \(address), then come back here. If the email hasn’t arrived, tap Resend Email.")
                .foregroundStyle(.secondary)
            Button { run(.verify) { try await sync?.checkVerification() } } label: {
                label("I've Verified My Email", for: .verify)
            }
            .disabled(isWorking || !isOnline)
            Button { run(.resend) { try await sync?.resendVerification() } } label: {
                label("Resend Email", for: .resend)
            }
            .disabled(isWorking || !isOnline)
        }
        useAnotherAccount
    }

    private var useAnotherAccount: some View {
        Section {
            Button("Use Another Account", role: .destructive) {
                do {
                    try sync?.cancelVerification()
                    password = ""
                    errorText = nil
                } catch {
                    errorText = error.userMessage
                }
            }
            .disabled(isWorking)
        }
    }

    /// A button title, with a spinner while its operation runs. The spinner always takes
    /// its space beside the title, so nothing shifts or overlaps when it appears.
    private func label(_ title: LocalizedStringKey, for action: Pending) -> some View {
        HStack {
            Text(title)
            Spacer()
            ProgressView()
                .opacity(pending == action ? 1 : 0)
                .accessibilityHidden(pending != action)
        }
    }

    private func run(_ action: Pending, reportsUnverified: Bool = true, _ operation: @escaping () async throws -> Void) {
        guard !isWorking else { return }
        pending = action
        errorText = nil
        Task {
            defer { pending = nil }
            do {
                try await operation()
            } catch SyncFailure.verification where !reportsUnverified {
                return
            } catch {
                errorText = error.userMessage
            }
        }
    }

    private func handleApple(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let token = credential.identityToken.flatMap({ String(data: $0, encoding: .utf8) }) else {
                errorText = String(appLocalized: "Couldn’t sign in with Apple. Try again.")
                return
            }
            let rawNonce = nonce
            run(.apple) { try await sync?.signInWithApple(idToken: token, rawNonce: rawNonce, fullName: credential.fullName) }
        case .failure(let error):
            if (error as? ASAuthorizationError)?.code != .canceled {
                errorText = error.userMessage
            }
        }
    }
}

/// Asks for a fresh Sign in with Apple before deleting the account.
private struct AppleReauthenticationView: View {
    let onConfirm: (SyncEngine.Reauthentication) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var nonce = ""
    @State private var errorText: String?

    var body: some View {
        VStack(spacing: 16) {
            Text("Confirm with Apple")
                .font(.headline)
            Text("Sign in with Apple once more to delete your account.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            SignInWithAppleButton(.continue) { request in
                nonce = AppleNonce.random()
                request.nonce = AppleNonce.sha256(nonce)
            } onCompletion: { result in
                switch result {
                case .success(let authorization):
                    guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                          let token = credential.identityToken.flatMap({ String(data: $0, encoding: .utf8) }) else {
                        errorText = String(appLocalized: "Couldn’t sign in with Apple. Try again.")
                        return
                    }
                    let code = credential.authorizationCode.flatMap { String(data: $0, encoding: .utf8) }
                    onConfirm(.apple(idToken: token, rawNonce: nonce, authorizationCode: code))
                case .failure(let error):
                    if (error as? ASAuthorizationError)?.code != .canceled { errorText = error.userMessage }
                }
            }
            .frame(height: 44)
            if let errorText {
                Text(errorText).foregroundStyle(.red)
            }
            Button("Cancel", role: .cancel) { dismiss() }
        }
        .padding()
        .presentationDetents([.height(260)])
    }
}

/// The nonce that ties a Sign in with Apple request to the Firebase credential.
enum AppleNonce {
    static func random() -> String {
        let characters = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var generator = SystemRandomNumberGenerator()
        return String((0..<32).map { _ in characters.randomElement(using: &generator)! })
    }

    static func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
