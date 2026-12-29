import XCTest
@testable import SmartClickCore

final class ConnectionRetryTests: XCTestCase {
    func testRetryExhaustsAtFiveAttempts() async {
        actor AttemptTracker {
            var attempts = 0
            func increment() -> Int {
                attempts += 1
                return attempts
            }
        }
        let tracker = AttemptTracker()

        do {
            try await RetryManager.retryOperation(maxAttempts: 5, delay: 0.01) {
                _ = await tracker.increment()
                throw URLError(.cannotConnectToHost)
            }
            XCTFail("Should have thrown error after 5 attempts")
        } catch {
            let total = await tracker.attempts
            XCTAssertEqual(total, 5)
        }
    }

    func testRetrySuccessAfterSomeFailures() async throws {
        actor AttemptTracker {
            var attempts = 0
            func increment() -> Int {
                attempts += 1
                return attempts
            }
        }
        let tracker = AttemptTracker()

        let result = try await RetryManager.retryOperation(maxAttempts: 5, delay: 0.01) {
            let current = await tracker.increment()
            if current < 3 {
                throw URLError(.cannotConnectToHost)
            }
            return "Connected"
        }
        XCTAssertEqual(result, "Connected")
        let total = await tracker.attempts
        XCTAssertEqual(total, 3)
    }
}
