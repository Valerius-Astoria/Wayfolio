import Testing
@testable import Wayfolio

@MainActor
struct AuthRequestTimeoutTests {
    @Test func successfulRequestReturnsItsValue() async throws {
        let result = try await withAccountRequestTimeout { "Signed in" }
        #expect(result == "Signed in")
    }

    @Test func deadlineReturnsBeforeAnUncancellableRequestFinishes() async throws {
        var reply: CheckedContinuation<String, Never>?
        do {
            _ = try await withAccountRequestTimeout(after: .milliseconds(100)) {
                await withCheckedContinuation { reply = $0 }
            }
            Issue.record("The SDK request has not returned and should time out")
        } catch SyncFailure.accountTimeout {
            try #require(reply).resume(returning: "Late SDK response")
        }
    }
}
