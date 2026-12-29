import Foundation

public final class LocalMediaServer: @unchecked Sendable {
    public static let shared = LocalMediaServer()
    private var activeFilePath: String? = nil
    private var randomUUID: String = ""
    public private(set) var port: UInt16 = 8080
    public private(set) var isRunning: Bool = false

    private init() {}

    @discardableResult
    public func startServer(filePath: String) -> String? {
        stopServer()
        self.activeFilePath = filePath
        self.randomUUID = UUID().uuidString
        self.isRunning = true
        return "http://127.0.0.1:\(port)/cast/\(randomUUID)/media"
    }

    public func stopServer() {
        self.activeFilePath = nil
        self.isRunning = false
    }

    public func getActiveMediaUrl() -> String? {
        guard isRunning else { return nil }
        return "http://127.0.0.1:\(port)/cast/\(randomUUID)/media"
    }
}
