import AuthenticationServices
import SwiftUI

/// Email and Apple sign-in. The map stays behind this until a verified user has a username.
struct SignInView: View {
    @Environment(AuthSession.self) private var session
    @Environment(\.colorScheme) private var colorScheme
    @FocusState private var focusedField: CredentialField?
    @State private var isCreatingAccount = false
    @State private var email = ""
    @State private var password = ""
    @State private var confirmedPassword = ""
    @State private var isPasswordRevealed = false
    @State private var isConfirmationRevealed = false
    @State private var acceptedTerms = false
    @State private var emailFinishedEditing = false
    @State private var errorMessage: String?
    @State private var pendingMethod: SignInMethod?
    @State private var appleNonce: String?
    @State private var isShowingTerms = false
    @State private var isResettingPassword = false
    @State private var keyboardOverlap: CGFloat = 0
    @State private var termsHeight: CGFloat = 0

    init(
        email: String = "",
        password: String = "",
        confirmedPassword: String = "",
        isCreatingAccount: Bool = false,
        acceptedTerms: Bool = false,
        emailFinishedEditing: Bool = false
    ) {
        _email = State(initialValue: email)
        _password = State(initialValue: password)
        _confirmedPassword = State(initialValue: confirmedPassword)
        _isCreatingAccount = State(initialValue: isCreatingAccount)
        _acceptedTerms = State(initialValue: acceptedTerms)
        _emailFinishedEditing = State(initialValue: emailFinishedEditing)
    }

    private enum CredentialField: Hashable { case email, password, confirmation }
    private enum SignInMethod { case email, apple }

    private var isBusy: Bool { pendingMethod != nil }
    private var strength: PasswordStrength { PasswordStrength(password) }
    private var canContinueWithApple: Bool { acceptedTerms && !isBusy }
    private var emailIssue: String? {
        EmailAddress.issue(
            in: email,
            isFocused: focusedField == .email,
            didFinishEditing: emailFinishedEditing
        )
    }
    private var confirmationIssue: String? {
        guard isCreatingAccount, !confirmedPassword.isEmpty, confirmedPassword != password else { return nil }
        return "Passwords do not match."
    }
    private var canSubmitEmail: Bool {
        guard acceptedTerms, !isBusy else { return false }
        guard EmailAddress.isValid(email), !password.isEmpty else { return false }
        guard isCreatingAccount else { return true }
        return strength.isAcceptable && confirmedPassword == password
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
            GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    SignInHeader(isCreatingAccount: isCreatingAccount)

                    VStack(alignment: .leading, spacing: 6) {
                        CredentialEntry(
                            systemImage: "envelope",
                            title: "Email",
                            prompt: "name@example.com",
                            text: $email,
                            contentType: .username,
                            keyboard: .emailAddress,
                            isSecure: false,
                            isRevealed: false,
                            submitLabel: .next,
                            onSubmit: { focusedField = .password },
                            focus: $focusedField,
                            field: .email,
                            fieldIdentity: "email"
                        )
                        if let emailIssue {
                            FieldIssueText(message: emailIssue)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        CredentialEntry(
                            systemImage: "lock",
                            title: "Password",
                            prompt: "Password",
                            text: $password,
                            contentType: isCreatingAccount ? .newPassword : .password,
                            isSecure: true,
                            isRevealed: isPasswordRevealed,
                            onToggleVisibility: revealPassword,
                            submitLabel: isCreatingAccount ? .next : .go,
                            onSubmit: {
                                if isCreatingAccount {
                                    focusedField = .confirmation
                                } else {
                                    submitEmail()
                                }
                            },
                            focus: $focusedField,
                            field: .password,
                            fieldIdentity: isCreatingAccount ? "new-password" : "password"
                        )
                        if isCreatingAccount, !strength.unmetRules.isEmpty {
                            FieldIssueList(messages: strength.unmetRules)
                        }
                    }

                    if isCreatingAccount {
                        VStack(alignment: .leading, spacing: 6) {
                            CredentialEntry(
                                systemImage: "lock",
                                title: "Confirm password",
                                prompt: "Confirm password",
                                text: $confirmedPassword,
                                contentType: .newPassword,
                                isSecure: true,
                                isRevealed: isConfirmationRevealed,
                                onToggleVisibility: revealConfirmation,
                                submitLabel: .go,
                                onSubmit: submitEmail,
                                focus: $focusedField,
                                field: .confirmation,
                                fieldIdentity: "confirmation"
                            )
                            if let confirmationIssue {
                                FieldIssueText(message: confirmationIssue)
                            }
                        }
                    } else {
                        HStack {
                            Spacer(minLength: 0)
                            Button("Forgot password?", action: presentPasswordReset)
                                .font(.subheadline)
                                .frame(minHeight: 44)
                        }
                    }

                    if let errorMessage {
                        Text(LocalizedStringKey(errorMessage))
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    AccountSubmitButton(
                        title: isCreatingAccount ? "Create account" : "Sign in",
                        isBusy: pendingMethod == .email,
                        isEnabled: canSubmitEmail,
                        action: submitEmail
                    )

                    HStack {
                        VStack { Divider() }
                        Text("or")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        VStack { Divider() }
                    }
                    .accessibilityHidden(true)

                    SignInWithAppleButton(.continue, onRequest: configureApple, onCompletion: completeApple)
                        .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                        .frame(maxWidth: .infinity)
                        .frame(height: AuthButtonMetrics.height)
                        .clipShape(.rect(cornerRadius: 12))
                        .opacity(canContinueWithApple || pendingMethod == .apple ? 1 : 0.45)
                        .disabled(!canContinueWithApple)
                        .allowsHitTesting(canContinueWithApple)

                    Button(action: { isCreatingAccount.toggle() }) {
                        Text(isCreatingAccount
                             ? "Already have an account? Sign in"
                             : "Don't have an account? Create account")
                            .font(.subheadline)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .center)
                .disabled(isBusy)
            }
            .scrollDismissesKeyboard(.interactively)
            }
            .padding(.bottom, max(0, keyboardOverlap - termsHeight))

            TermsConsentBar(isAccepted: $acceptedTerms, viewTerms: { isShowingTerms = true })
                .disabled(isBusy)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { height in
                    var transaction = Transaction()
                    transaction.disablesAnimations = true
                    withTransaction(transaction) {
                        termsHeight = height
                    }
                }
            }
            .ignoresSafeArea(.keyboard, edges: .bottom)
            .background {
                KeyboardOverlapReader(overlap: $keyboardOverlap)
            }
            .toolbar(.hidden, for: .navigationBar)
            .onChange(of: focusedField) { previous, current in
                if previous == .email, current != .email {
                    emailFinishedEditing = true
                }
            }
            .onChange(of: isCreatingAccount) {
                errorMessage = nil
                password = ""
                confirmedPassword = ""
                isPasswordRevealed = false
                isConfirmationRevealed = false
            }
            .sheet(isPresented: $isShowingTerms) {
                TermsOfUseView()
            }
            .sheet(isPresented: $isResettingPassword) {
                PasswordResetSheet(email: email)
            }
        }
    }

    private func revealPassword() {
        isPasswordRevealed.toggle()
        focusedField = .password
    }

    private func revealConfirmation() {
        isConfirmationRevealed.toggle()
        focusedField = .confirmation
    }

    private func presentPasswordReset() {
        focusedField = nil
        isResettingPassword = true
    }

    private func submitEmail() {
        guard canSubmitEmail else { return }
        focusedField = nil
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        pendingMethod = .email
        errorMessage = nil
        Task {
            defer { pendingMethod = nil }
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
        pendingMethod = .apple
        errorMessage = nil
        Task {
            defer { pendingMethod = nil }
            do {
                let authorization = try result.get()
                try await session.signInWithApple(authorization: authorization, nonce: nonce)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

}

/// A password is acceptable when it has 8 characters, a letter, and a number.
struct PasswordStrength {
    let password: String

    init(_ password: String) { self.password = password }

    var hasLength: Bool { password.count >= 8 }
    var hasLetter: Bool { password.contains(where: \.isLetter) }
    var hasNumber: Bool { password.contains(where: \.isNumber) }
    var hasLetterAndNumber: Bool { hasLetter && hasNumber }
    var isAcceptable: Bool { hasLength && hasLetterAndNumber }

    /// Unmet rules for a password the user has started typing. Empty while the field is blank.
    var unmetRules: [String] {
        guard !password.isEmpty else { return [] }
        var rules: [String] = []
        if !hasLength { rules.append("Use at least 8 characters.") }
        if !hasLetter { rules.append("Include a letter.") }
        if !hasNumber { rules.append("Include a number.") }
        return rules
    }
}

/// Account field. `textContentType` stays on the text field itself so Password AutoFill can see it.
private struct CredentialEntry<Field: Hashable>: View {
    let systemImage: String
    let title: LocalizedStringKey
    /// A `String`, not a localized key: an address such as name@example.com is otherwise shown as a link.
    let prompt: String
    @Binding var text: String
    let contentType: UITextContentType
    var keyboard: UIKeyboardType = .default
    let isSecure: Bool
    let isRevealed: Bool
    var onToggleVisibility: (() -> Void)?
    let submitLabel: SubmitLabel
    let onSubmit: () -> Void
    let focus: FocusState<Field?>.Binding
    let field: Field
    /// Rebuilds the text field when the content type changes. UIKit otherwise keeps the old type.
    let fieldIdentity: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .foregroundStyle(.secondary)
                .frame(width: 22)
                .accessibilityHidden(true)
            entry
            if let onToggleVisibility {
                Button(
                    isRevealed ? "Hide password" : "Show password",
                    systemImage: isRevealed ? "eye.slash" : "eye",
                    action: onToggleVisibility
                )
                .labelStyle(.iconOnly)
                .foregroundStyle(.secondary)
                .frame(minWidth: 44, minHeight: 44)
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, onToggleVisibility == nil ? 16 : 4)
        .frame(minHeight: 52)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private var entry: some View {
        ZStack(alignment: .leading) {
            if text.isEmpty {
                Text(prompt)
                    .foregroundStyle(.tertiary)
                    .allowsHitTesting(false)
            }
            if isSecure && !isRevealed {
                SecureField("", text: $text)
                    .accessibilityLabel(Text(title))
                    .credentialField(
                        contentType: contentType,
                        keyboard: keyboard,
                        submitLabel: submitLabel,
                        onSubmit: onSubmit,
                        focus: focus,
                        equals: field,
                        identity: fieldIdentity
                    )
            } else {
                TextField("", text: $text)
                    .accessibilityLabel(Text(title))
                    .credentialField(
                        contentType: contentType,
                        keyboard: keyboard,
                        submitLabel: submitLabel,
                        onSubmit: onSubmit,
                        focus: focus,
                        equals: field,
                        identity: fieldIdentity
                    )
            }
        }
    }
}

private extension View {
    func credentialField<Field: Hashable>(
        contentType: UITextContentType,
        keyboard: UIKeyboardType,
        submitLabel: SubmitLabel,
        onSubmit: @escaping () -> Void,
        focus: FocusState<Field?>.Binding,
        equals field: Field,
        identity: String
    ) -> some View {
        self
            .textContentType(contentType)
            .keyboardType(keyboard)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(submitLabel)
            .onSubmit(onSubmit)
            .focused(focus, equals: field)
            .id(identity)
    }
}

private struct FieldIssueText: View {
    let message: String

    var body: some View {
        Text(LocalizedStringKey(message))
            .font(.footnote)
            .foregroundStyle(.red)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct FieldIssueList: View {
    let messages: [String]

    var body: some View {
        if !messages.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(messages, id: \.self) { message in
                    Text(LocalizedStringKey(message))
                }
            }
            .font(.footnote)
            .foregroundStyle(.red)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct SignInHeader: View {
    let isCreatingAccount: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Wayfolio")
                .font(.largeTitle.bold())
            Text(isCreatingAccount
                 ? "Create an account to save your routes."
                 : "Sign in to sync your adventures.")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct AccountSubmitButton: View {
    let title: LocalizedStringKey
    let isBusy: Bool
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isBusy {
                    ProgressView()
                }
                Text(title)
            }
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 32)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.roundedRectangle(radius: 12))
        .controlSize(.large)
        .tint(.blue)
        .foregroundStyle(isEnabled ? Color.white : Color.secondary)
        .disabled(!isEnabled)
    }
}

private enum AuthButtonMetrics {
    static let height: CGFloat = 50
}

/// Reports how much of this view the keyboard covers, so the form can stay above it
/// while the terms bar remains at the bottom of the page.
private struct KeyboardOverlapReader: View {
    @Binding var overlap: CGFloat

    var body: some View {
        GeometryReader { proxy in
            Color.clear
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notification in
                    guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
                    let container = proxy.frame(in: .global)
                    let covered = max(0, container.maxY - frame.minY)
                    let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
                    withAnimation(.easeOut(duration: duration)) {
                        overlap = covered
                    }
                }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct TermsConsentBar: View {
    @Binding var isAccepted: Bool
    let viewTerms: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Button(action: { isAccepted.toggle() }) {
                HStack(alignment: .center, spacing: 8) {
                    Image(systemName: isAccepted ? "checkmark.square.fill" : "square")
                        .accessibilityHidden(true)
                    Text("I have read and agree to the Terms of Use")
                        .font(.footnote)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .buttonStyle(.plain)
            .frame(minHeight: 44)
            .accessibilityAddTraits(.isToggle)
            .accessibilityValue(Text(isAccepted ? "Checked" : "Not checked"))

            Button("View terms", action: viewTerms)
                .font(.footnote)
                .frame(minHeight: 44)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 4)
        .background(.bar)
    }
}

private struct TermsOfUseView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    TermsBlock(
                        title: "Account",
                        text: "You need an account to sync adventures across devices. You can sign in with email or Apple, and you can sign out at any time."
                    )
                    TermsBlock(
                        title: "Your content",
                        text: "Routes, clues, and notes you create stay associated with your account. You are responsible for the content you add."
                    )
                    TermsBlock(
                        title: "Location",
                        text: "Wayfolio uses your location to show the map, nearby places, and the route you are following."
                    )
                }
                .padding(24)
            }
            .navigationTitle("Terms of Use")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done", action: dismiss.callAsFunction)
                }
            }
        }
    }
}

private struct TermsBlock: View {
    let title: LocalizedStringKey
    let text: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
            Text(text)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PasswordResetSheet: View {
    @Environment(AuthSession.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var email: String
    @State private var finishedEditing: Bool
    @State private var isSending = false
    @State private var didSend = false
    @State private var errorMessage: String?
    @FocusState private var focusedField: Field?

    private enum Field: Hashable { case email }

    init(email: String) {
        _email = State(initialValue: email)
        _finishedEditing = State(initialValue: !EmailAddress.normalized(email).isEmpty)
    }

    private var emailIssue: String? {
        EmailAddress.issue(in: email, isFocused: focusedField == .email, didFinishEditing: finishedEditing)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if didSend {
                        Text("If an account exists for this address, we sent a reset message.")
                    } else {
                        Text("Enter the email for your account. If an account exists, we will send a reset message.")
                            .foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 6) {
                            CredentialEntry(
                                systemImage: "envelope",
                                title: "Email",
                                prompt: "name@example.com",
                                text: $email,
                                contentType: .emailAddress,
                                keyboard: .emailAddress,
                                isSecure: false,
                                isRevealed: false,
                                submitLabel: .send,
                                onSubmit: send,
                                focus: $focusedField,
                                field: .email,
                                fieldIdentity: "reset-email"
                            )
                            if let emailIssue {
                                FieldIssueText(message: emailIssue)
                            }
                        }
                        if let errorMessage {
                            Text(LocalizedStringKey(errorMessage))
                                .font(.footnote)
                                .foregroundStyle(.red)
                        }
                        AccountSubmitButton(
                            title: "Send reset message",
                            isBusy: isSending,
                            isEnabled: EmailAddress.isValid(email) && !isSending,
                            action: send
                        )
                    }
                    #if DEBUG
                    Text("When using the local Auth emulator, the message is not delivered to a real inbox. Open the Emulator UI and use the reset link shown there.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    #endif
                }
                .padding(24)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Reset password")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(didSend ? "Done" : "Cancel", action: dismiss.callAsFunction)
                }
            }
            .onChange(of: focusedField) { previous, current in
                if previous == .email, current != .email {
                    finishedEditing = true
                }
            }
        }
    }

    private func send() {
        focusedField = nil
        finishedEditing = true
        guard EmailAddress.isValid(email), !isSending else { return }
        isSending = true
        errorMessage = nil
        Task {
            defer { isSending = false }
            do {
                try await session.sendPasswordReset(to: email)
                didSend = true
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

#Preview("Sign in") {
    SignInView()
        .environment(AuthSession())
}

#Preview("Create account") {
    SignInView(
        email: "ada@",
        password: "short",
        confirmedPassword: "other",
        isCreatingAccount: true,
        emailFinishedEditing: true
    )
    .environment(AuthSession())
}

#Preview("Sign in, dark") {
    SignInView(acceptedTerms: true)
        .environment(AuthSession())
        .environment(\.colorScheme, .dark)
        .preferredColorScheme(.dark)
}

#Preview("Sign in, Chinese") {
    SignInView(email: "ada@example.com", password: "password1", acceptedTerms: true)
        .environment(AuthSession())
        .environment(\.locale, Locale(identifier: "zh-Hans"))
}
