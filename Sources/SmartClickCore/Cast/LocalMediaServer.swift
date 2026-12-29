import Foundation
#if canImport(Network)
import Network
#endif

public final class LocalMediaServer: @unchecked Sendable {
    public static let shared = LocalMediaServer()

    #if canImport(Network)
    private var listener: Any? = nil
    #endif

    private var activeFilePath: String? = nil
    private var randomUUID: String = ""
    public private(set) var port: UInt16 = 8080
    public private(set) var isRunning: Bool = false

    private init() {}

    @discardableResult
    public func startServer(filePath: String, port: UInt16 = 8080) -> String? {
        stopServer()
        self.activeFilePath = filePath
        self.randomUUID = UUID().uuidString
        self.port = port
        self.isRunning = true

        #if canImport(Network)
        do {
            let parameters = NWParameters.tcp
            let listener = try NWListener(using: parameters, on: NWEndpoint.Port(rawValue: port)!)
            listener.newConnectionHandler = { [weak self] connection in
                self?.handleConnection(connection)
            }
            listener.start(queue: DispatchQueue(label: "com.smartclick.httpserver"))
            self.listener = listener
        } catch {
            print("Failed to start NWListener: \(error)")
        }
        #endif

        return "http://127.0.0.1:\(port)/cast/\(randomUUID)/media"
    }

    public func stopServer() {
        #if canImport(Network)
        (listener as? NWListener)?.cancel()
        listener = nil
        #endif
        activeFilePath = nil
        isRunning = false
    }

    public func getActiveMediaUrl() -> String? {
        guard isRunning else { return nil }
        return "http://127.0.0.1:\(port)/cast/\(randomUUID)/media"
    }

    #if canImport(Network)
    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: DispatchQueue(label: "com.smartclick.connection"))
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, _ in
            guard let self = self, let data = data, let requestString = String(data: data, encoding: .utf8) else {
                connection.cancel()
                return
            }

            if requestString.contains("/cast/\(self.randomUUID)/media") {
                let fileData = (try? Data(contentsOf: URL(fileURLWithPath: self.activeFilePath ?? ""))) ?? Data("Mock Video Content".utf8)
                let contentType = self.activeFilePath?.hasSuffix(".mp4") == true ? "video/mp4" : "image/jpeg"

                let headers = "HTTP/1.1 200 OK\r\nContent-Type: \(contentType)\r\nContent-Length: \(fileData.count)\r\nConnection: close\r\n\r\n"
                var responseData = headers.data(using: .utf8)!
                responseData.append(fileData)

                connection.send(content: responseData, completion: .contentProcessed({ _ in
                    connection.cancel()
                }))
            } else {
                let notFound = "HTTP/1.1 404 Not Found\r\nConnection: close\r\n\r\n"
                connection.send(content: notFound.data(using: .utf8), completion: .contentProcessed({ _ in
                    connection.cancel()
                }))
            }
        }
    }
    #endif
}
