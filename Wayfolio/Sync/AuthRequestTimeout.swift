/// A Firebase SDK request may ignore Swift task cancellation. Return to the
/// caller at the deadline and ignore any result that arrives later.
@MainActor
func withAccountRequestTimeout<Value: Sendable>(
    after duration: Duration = .seconds(15),
    operation: @escaping @MainActor () async throws -> Value
) async throws -> Value {
    try Task.checkCancellation()
    let deadline = ContinuousClock.now + duration
    return try await withCheckedThrowingContinuation { continuation in
        var finished = false
        var timer: Task<Void, Never>?
        func finish(_ result: Result<Value, Error>) {
            guard !finished else { return }
            finished = true
            timer?.cancel()
            if ContinuousClock.now >= deadline {
                continuation.resume(throwing: SyncFailure.accountTimeout)
            } else {
                continuation.resume(with: result)
            }
        }

        let request = Task {
            do {
                try Task.checkCancellation()
                finish(.success(try await operation()))
            } catch {
                finish(.failure(error))
            }
        }
        timer = Task {
            do { try await Task.sleep(until: deadline, clock: .continuous) } catch { return }
            request.cancel()
            finish(.failure(SyncFailure.accountTimeout))
        }
    }
}
