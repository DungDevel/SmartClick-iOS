import Foundation

public struct RetryManager {
    @discardableResult
    public static func retryOperation<T>(maxAttempts: Int = 3, delay: TimeInterval = 0.5, operation: @Sendable () async throws -> T) async throws -> T {
        var attempts = 0
        while true {
            do {
                attempts += 1
                return try await operation()
            } catch {
                if attempts >= maxAttempts {
                    throw error
                }
                try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            }
        }
    }
}
