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
    private let userDefaults: UserDefaults
    private let userDefaultsKey = "com.smartclick.connection_logs_data"
    private let maxEntries: Int

    public init(userDefaults: UserDefaults = .standard, maxEntries: Int = 200) {
        self.userDefaults = userDefaults
        self.maxEntries = maxEntries
        if let data = userDefaults.data(forKey: userDefaultsKey),
           let decoded = try? JSONDecoder().decode([ConnectionLogEntry].self, from: data) {
            self.entries = decoded
        } else {
            self.entries = []
        }
    }

    public func addLog(_ message: String) {
        let sanitized = message
            .replacingOccurrences(of: "token=", with: "token=[FILTERED]")
            .replacingOccurrences(of: "client-key=", with: "client-key=[FILTERED]")
            .replacingOccurrences(of: "token", with: "[FILTERED]")
            .replacingOccurrences(of: "clientKey", with: "[FILTERED]")

        queue.sync(flags: .barrier) {
            self.entries.append(ConnectionLogEntry(message: sanitized))
            if self.entries.count > self.maxEntries {
                self.entries.removeFirst()
            }
            if let encoded = try? JSONEncoder().encode(self.entries) {
                self.userDefaults.set(encoded, forKey: self.userDefaultsKey)
            }
        }
    }

    public func getLogs() -> [ConnectionLogEntry] {
        return queue.sync { entries }
    }

    public func clearLogs() {
        queue.sync(flags: .barrier) {
            self.entries.removeAll()
            self.userDefaults.removeObject(forKey: self.userDefaultsKey)
        }
    }
}
