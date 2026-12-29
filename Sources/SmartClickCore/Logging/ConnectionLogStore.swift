import Foundation

public struct ConnectionLogEntry: Identifiable, Sendable, Codable {
    public let id: String
    public let timestamp: Date
    public let message: String

    public init(id: String = UUID().uuidString, timestamp: Date = Date(), message: String) {
        self.id = id
        self.timestamp = timestamp
        self.message = message
    }
}

public final class ConnectionLogStore: @unchecked Sendable {
    public static let shared = ConnectionLogStore()
    private let queue = DispatchQueue(label: "com.smartclick.logs", attributes: .concurrent)
    private var entries: [ConnectionLogEntry] = []

    public init() {}

    public func addLog(_ message: String) {
        let sanitized = message
            .replacingOccurrences(of: "token=", with: "token=[FILTERED]")
            .replacingOccurrences(of: "client-key=", with: "client-key=[FILTERED]")
            .replacingOccurrences(of: "token", with: "[FILTERED]")
            .replacingOccurrences(of: "clientKey", with: "[FILTERED]")

        queue.async(flags: .barrier) {
            self.entries.append(ConnectionLogEntry(message: sanitized))
            if self.entries.count > 100 {
                self.entries.removeFirst()
            }
        }
    }

    public func getLogs() -> [ConnectionLogEntry] {
        return queue.sync { entries }
    }

    public func clearLogs() {
        queue.async(flags: .barrier) {
            self.entries.removeAll()
        }
    }
}
