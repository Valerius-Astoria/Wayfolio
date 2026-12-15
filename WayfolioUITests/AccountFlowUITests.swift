import XCTest

/// Taps through the account screens against the Firebase Emulator Suite.
///
/// Run inside `firebase emulators:exec --only auth,firestore,storage` with
/// `TEST_RUNNER_WAYFOLIO_EMULATORS=1` set for `xcodebuild test`.
@MainActor
final class AccountFlowUITests: XCTestCase {
    private let authBase = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/projects/wayfolio-2868b"
    private var app: XCUIApplication!

    override func setUp() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["WAYFOLIO_EMULATORS"] == "1", "Needs the emulators")
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["WAYFOLIO_UI_TESTING"] = "1"
        app.launch()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow While Using App"]
        if allow.waitForExistence(timeout: 5) { allow.tap() }
    }

    func testSignUpVerifyLogOutLogInAndDeleteAccount() async throws {
        let email = "ui-\(UUID().uuidString.prefix(8).lowercased())@example.com"
        let password = "correct-horse"

        app.buttons["User"].firstMatch.tap()
        let openAuth = app.buttons["auth.open"]
        try reveal(openAuth)
        openAuth.tap()

        // The screen opens on Sign Up. Signing up leads to the verification step, on the same screen.
        try fill(email: email, password: password)
        let verified = app.buttons["I've Verified My Email"]
        try require(verified.waitForExistence(timeout: 20), "Sign Up moves to the verification step")
        try require(app.buttons["Resend Email"].exists, "The verification step can resend the email")
        snapshot("Verification step")

        try await markVerified(email)
        try reveal(verified)
        verified.tap()

        // Signed in: the screen closes and the account actions sit at the bottom of the profile.
        let logOut = app.buttons["Log Out"]
        try reveal(logOut, timeout: 20)
        try require(app.buttons["Delete Account"].exists, "Delete Account is next to Log Out")
        try require(!openAuth.exists, "A signed-in profile has no Sign Up / Log In")
        snapshot("Signed in")

        logOut.tap()
        let confirmLogOut = app.alerts["Log Out?"]
        try require(confirmLogOut.waitForExistence(timeout: 5), "Logging out asks for confirmation")
        confirmLogOut.buttons["Log Out"].tap()
        try reveal(openAuth, timeout: 20, scrollingUp: false)
        openAuth.tap()
        // In Sign Up mode the only "Log In" button is the mode segment.
        let logInMode = app.buttons["Log In"].firstMatch
        try require(logInMode.waitForExistence(timeout: 5), "The screen offers Log In")
        logInMode.tap()
        try fill(email: email, password: password)
        try reveal(logOut, timeout: 20)

        app.buttons["Delete Account"].tap()
        let confirm = app.alerts["Delete Account?"]
        try require(confirm.waitForExistence(timeout: 5), "Deletion asks for confirmation")
        confirm.buttons["Delete"].tap()
        let passwordPrompt = app.alerts["Confirm Your Password"]
        try require(passwordPrompt.waitForExistence(timeout: 5), "Deletion asks for the password")
        passwordPrompt.secureTextFields.firstMatch.tap()
        passwordPrompt.secureTextFields.firstMatch.typeText(password)
        passwordPrompt.buttons["Delete Account"].tap()

        // The profile sheet stays up and returns to the guest state.
        try reveal(openAuth, timeout: 30, scrollingUp: false)
        try require(app.buttons["User"].firstMatch.exists, "The sheet is still visible")
        snapshot("Deleted, back to guest")
        let remaining = try await lookup(email)
        XCTAssertNil(remaining, "The Firebase user is deleted")
    }

    // MARK: Helpers

    private func fill(email: String, password: String) throws {
        let emailField = app.textFields["auth.email"]
        try require(emailField.waitForExistence(timeout: 5), "The sign-in form is shown")
        emailField.tap()
        emailField.typeText(email)
        let passwordField = app.secureTextFields["auth.password"]
        passwordField.tap()
        // A new-password field offers AutoFill's strong password. Decline it and type our own.
        if app.buttons["GenerateStrongPasswordButton"].waitForExistence(timeout: 2) {
            app.buttons["xmark"].firstMatch.tap()
            passwordField.tap()
        }
        passwordField.typeText(password)
        let submit = app.buttons["auth.submit"]
        try require(submit.isEnabled, "Email and password are filled in")
        submit.tap()

    }

    /// Waits for `element`, scrolling the sheet until it can be tapped.
    private func reveal(_ element: XCUIElement, timeout: TimeInterval = 10, scrollingUp: Bool = true) throws {
        // Rows of a lazy list exist only once scrolled into view, so scroll while waiting.
        let deadline = Date.now.addingTimeInterval(timeout)
        while Date.now < deadline {
            if element.waitForExistence(timeout: 1), element.isHittable { break }
            if !dismissSavePassword() {
                if scrollingUp { app.swipeUp() } else { app.swipeDown() }
            }
        }
        try require(element.exists && element.isHittable, "\(element) can't be tapped")
    }

    private struct FlowStopped: Error {}

    /// AutoFill offers to save the password, a few seconds after submitting, from its own process.
    /// Declining keeps the simulator's keychain clean.
    @discardableResult
    private func dismissSavePassword() -> Bool {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for notNow in [app.buttons["Not Now"], springboard.buttons["Not Now"]] where notNow.waitForExistence(timeout: 1) {
            notNow.tap()
            return true
        }
        return false
    }

    /// Async tests keep running after a failed assertion, so every check here throws.
    private func require(_ condition: Bool, _ message: String) throws {
        guard condition else {
            snapshot("Failure: \(message)")
            XCTFail(message)
            throw FlowStopped()
        }
    }

    private func snapshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func admin(_ method: String, _ body: [String: Any]) async throws -> [String: Any] {
        var request = URLRequest(url: try XCTUnwrap(URL(string: "\(authBase)/accounts:\(method)")))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer owner", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
    }

    /// The emulator's user id for `email`, or nil when there is none.
    private func lookup(_ email: String) async throws -> String? {
        let users = try await admin("lookup", ["email": [email]])["users"] as? [[String: Any]]
        return users?.first?["localId"] as? String
    }

    /// What clicking the verification link would do.
    private func markVerified(_ email: String) async throws {
        let found = try await lookup(email)
        let id = try XCTUnwrap(found)
        _ = try await admin("update", ["localId": id, "emailVerified": true])
    }
}
