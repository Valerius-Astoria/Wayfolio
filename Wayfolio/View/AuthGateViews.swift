import AuthenticationServices
import SwiftUI

/// Email, Apple, and Google sign-in. The map stays behind this until a verified user has a username.
struct SignInView: View {
    @Environment(AuthSession.self) private var session
    @State private var isCreatingAccount = false
    @State private var email = ""
    @State private var password = ""
    @State private var errorMessage: String?
    @State private var isBusy = false
    @State private var appleNonce: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(isCreatingAccount ? "Create account" : "Sign in")
                    .font(.largeTitle.bold())

                TextField("Email", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(12)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))

                SecureField("Password", text: $password)
                    .textContentType(isCreatingAccount ? .newPassword : .password)
                    .padding(12)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }

                Button(action: submitEmail) {
                    Text(isCreatingAccount ? "Create account" : "Sign in")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .disabled(isBusy || email.isEmpty || password.isEmpty)

                Button(isCreatingAccount ? "Already have an account? Sign in" : "Need an account? Create one") {
                    isCreatingAccount.toggle()
                    errorMessage = nil
                }
                .font(.subheadline)

                SignInWithAppleButton(.signIn, onRequest: configureApple, onCompletion: completeApple)
                    .signInWithAppleButtonStyle(.black)
                    .frame(height: 48)
                    .disabled(isBusy)

                Button(action: submitGoogle) {
                    Text("Sign in with Google")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.bordered)
                .disabled(isBusy)
            }
            .padding(24)
        }
    }

    private func submitEmail() {
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        isBusy = true
        errorMessage = nil
        Task {
            defer { isBusy = false }
            do {
                if isCreatingAccount {
                    try await session.createAccount(email: email, password: password)
                } else {
                    try await session.signIn(email: email, password: password)
                }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func configureApple(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = AppleSignInNonce.random()
        appleNonce = nonce
        request.requestedScopes = [.fullName, .email]
        request.nonce = AppleSignInNonce.sha256(nonce)
    }

    private func completeApple(_ result: Result<ASAuthorization, Error>) {
        guard let nonce = appleNonce else { return }
        isBusy = true
        errorMessage = nil
        Task {
            defer { isBusy = false }
            do {
                let authorization = try result.get()
                try await session.signInWithApple(authorization: authorization, nonce: nonce)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func submitGoogle() {
        isBusy = true
        errorMessage = nil
        Task {
            defer { isBusy = false }
            do {
                try await session.signInWithGoogle()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

/// Shown until a password account opens the verification message.
struct VerifyEmailView: View {
    @Environment(AuthSession.self) private var session
    @State private var errorMessage: String?
    @State private var notice: String?
    @State private var isBusy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Check your email")
                .font(.largeTitle.bold())
            Text("We sent a verification message to \(session.email). Open it to verify your address, then continue.")
            #if DEBUG
            Text("When using the local Auth emulator, the message is not delivered to a real inbox. Open the Emulator UI and use the verification link shown there.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            #endif
            if let notice {
                Text(notice)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
            Button("I've verified", action: reload)
                .buttonStyle(.borderedProminent)
                .disabled(isBusy)
            Button("Resend message", action: resend)
                .disabled(isBusy)
            Button("Sign Out", role: .destructive) {
                session.signOut()
            }
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func reload() {
        isBusy = true
        errorMessage = nil
        Task {
            defer { isBusy = false }
            do {
                try await session.reloadAccount()
                if case .verifyEmail = session.phase {
                    errorMessage = "That address is not verified yet."
                }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func resend() {
        isBusy = true
        errorMessage = nil
        Task {
            defer { isBusy = false }
            do {
                try await session.resendVerification()
                notice = "Verification message sent."
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

/// Username and nickname are required before the map opens. The username cannot be changed later.
struct ProfileSetupView: View {
    @Environment(AuthSession.self) private var session
    @State private var username = ""
    @State private var nickname = ""
    @State private var errorMessage: String?
    @State private var isBusy = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Set up your profile")
                    .font(.largeTitle.bold())
                Text("Choose a username and nickname. You cannot change the username later.")
                    .foregroundStyle(.secondary)
                TextField("Username", text: $username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(12)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                TextField("Nickname", text: $nickname)
                    .padding(12)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
                Button(action: save) {
                    Text("Save")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .disabled(isBusy)
                Button("Sign Out", role: .destructive) {
                session.signOut()
            }
            }
            .padding(24)
        }
    }

    private func save() {
        isBusy = true
        errorMessage = nil
        Task {
            defer { isBusy = false }
            do {
                try await session.saveProfile(username: username, nickname: nickname)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

struct ServiceUnavailableView: View {
    @Environment(AuthSession.self) private var session
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Could not load your profile")
                .font(.largeTitle.bold())
            Text(message)
                .foregroundStyle(.secondary)
            Button("Retry") {
                session.refresh()
            }
                .buttonStyle(.borderedProminent)
            Button("Sign Out", role: .destructive) {
                session.signOut()
            }
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
