import XCTest
@testable import SmartClickCore

final class ConnectionAttemptTests: XCTestCase {
    func testSuccessThenTimeoutDoesNotResumeTwice() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let attempt = ConnectionAttempt(continuation: continuation, timeout: 0.05, onTimeout: {})
            attempt.finish()
            Task {
                try? await Task.sleep(nanoseconds: 100_000_000)
                attempt.finish(throwing: URLError(.timedOut))
            }
        }
    }

    func testErrorThenTimeout() async {
        do {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                let attempt = ConnectionAttempt(continuation: continuation, timeout: 0.05, onTimeout: {})
                attempt.finish(throwing: URLError(.cannotConnectToHost))
            }
            XCTFail("Should have thrown error")
        } catch {
            // expected
        }
    }

    func testCancelThenSuccessMessage() async {
        do {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                let attempt = ConnectionAttempt(continuation: continuation, timeout: 1.0, onTimeout: {})
                attempt.cancel()
                attempt.finish() // should be ignored
            }
            XCTFail("Should have thrown cancelled error")
        } catch {
            // expected
        }
    }
}
