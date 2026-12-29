import Foundation

public final class ConnectionAttempt: @unchecked Sendable {
    private var continuation: CheckedContinuation<Void, Error>?
    private var timeoutTask: Task<Void, Never>?
    private var isFinished = false
    private let lock = NSLock()

    public init(continuation: CheckedContinuation<Void, Error>, timeout: TimeInterval = 30.0, onTimeout: @escaping @Sendable () -> Void) {
        self.continuation = continuation
        self.timeoutTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
            if !Task.isCancelled {
                onTimeout()
                self.finish(throwing: URLError(.timedOut))
            }
        }
    }

    public func finish() {
        lock.lock()
        defer { lock.unlock() }
        guard !isFinished else { return }
        isFinished = true
        timeoutTask?.cancel()
        let cont = continuation
        continuation = nil
        cont?.resume()
    }

    public func finish(throwing error: Error) {
        lock.lock()
        defer { lock.unlock() }
        guard !isFinished else { return }
        isFinished = true
        timeoutTask?.cancel()
        let cont = continuation
        continuation = nil
        cont?.resume(throwing: error)
    }

    public func cancel() {
        finish(throwing: URLError(.cancelled))
    }
}
