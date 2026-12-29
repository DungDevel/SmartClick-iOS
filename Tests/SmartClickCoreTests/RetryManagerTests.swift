import XCTest
@testable import SmartClickCore

final class RetryManagerTests: XCTestCase {
    func testRetrySuccessAfterFailures() async throws {
        actor Counter {
            var count = 0
            func increment() -> Int {
                count += 1
                return count
            }
        }
        let counter = Counter()

        let result = try await RetryManager.retryOperation(maxAttempts: 3, delay: 0.05) {
            let attempts = await counter.increment()
            if attempts < 3 {
                throw URLError(.cannotConnectToHost)
            }
            return "Success"
        }
        XCTAssertEqual(result, "Success")
    }

    func testRetryExceedsMaxAttempts() async {
        actor Counter {
            var count = 0
            func increment() -> Int {
                count += 1
                return count
            }
        }
        let counter = Counter()

        do {
            _ = try await RetryManager.retryOperation(maxAttempts: 2, delay: 0.05) {
                _ = await counter.increment()
                throw URLError(.cannotConnectToHost)
            }
            XCTFail("Should have thrown error")
        } catch {
            // expected
        }
    }
}
