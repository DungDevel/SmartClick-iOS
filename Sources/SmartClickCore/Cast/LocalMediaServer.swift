import Foundation
#if canImport(Network)
import Network
#endif
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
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

        guard let wifiIp = getWiFiAddress() else {
            print("LocalMediaServer error: Hãy kết nối Wi-Fi")
            return nil
        }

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

        return "http://\(wifiIp):\(port)/cast/\(randomUUID)/media"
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
        guard isRunning, let wifiIp = getWiFiAddress() else { return nil }
        return "http://\(wifiIp):\(port)/cast/\(randomUUID)/media"
    }

    #if canImport(Network)
    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: DispatchQueue(label: "com.smartclick.connection"))
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, _ in
            guard let self = self, let data = data, let requestString = String(data: data, encoding: .utf8) else {
                connection.cancel()
                return
            }

            guard let httpRequest = HttpRequestParser.parseRequest(requestString) else {
                let badReq = "HTTP/1.1 400 Bad Request\r\nConnection: close\r\n\r\n"
                connection.send(content: badReq.data(using: .utf8), completion: .contentProcessed({ _ in connection.cancel() }))
                return
            }

            if httpRequest.path == "/cast/\(self.randomUUID)/media" {
                let filePath = self.activeFilePath ?? ""
                let contentType = filePath.hasSuffix(".mp4") ? "video/mp4" : "image/jpeg"

                let fileURL = URL(fileURLWithPath: filePath)
                let fileAttributes = (try? FileManager.default.attributesOfItem(atPath: filePath)) ?? [:]
                let fileSize = (fileAttributes[.size] as? Int) ?? 1024

                let rangeResponse = HttpRequestParser.makeRangeResponse(totalSize: fileSize, rangeHeader: httpRequest.rangeHeader)

                let headers = "HTTP/1.1 \(rangeResponse.statusCode) \(rangeResponse.statusMessage)\r\n" +
                              "Content-Type: \(contentType)\r\n" +
                              "Content-Length: \(rangeResponse.contentLength)\r\n" +
                              (rangeResponse.contentRange != nil ? "Content-Range: \(rangeResponse.contentRange!)\r\n" : "") +
                              "Accept-Ranges: bytes\r\n" +
                              "Connection: close\r\n\r\n"

                var responseData = headers.data(using: .utf8)!

                if let fileHandle = try? FileHandle(forReadingFrom: fileURL) {
                    defer { try? fileHandle.close() }
                    try? fileHandle.seek(toOffset: UInt64(rangeResponse.startOffset))
                    var bytesRemaining = rangeResponse.contentLength
                    let chunkSize = 64 * 1024

                    while bytesRemaining > 0 {
                        let toRead = min(bytesRemaining, chunkSize)
                        let chunk = fileHandle.readData(ofLength: toRead)
                        if chunk.isEmpty { break }
                        responseData.append(chunk)
                        bytesRemaining -= chunk.count
                    }
                } else {
                    responseData.append(Data("Mock Video Content".utf8))
                }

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

    private func getWiFiAddress() -> String? {
        var address: String?
        var ifaddrsPtr: UnsafeMutablePointer<ifaddrs>? = nil
        guard getifaddrs(&ifaddrsPtr) == 0 else { return nil }
        var ptr = ifaddrsPtr
        while ptr != nil {
            defer { ptr = ptr?.pointee.ifa_next }
            guard let interface = ptr?.pointee, let addr = interface.ifa_addr else { continue }
            let addrFamily = addr.pointee.sa_family
            if addrFamily == UInt8(AF_INET) {
                let name = String(cString: interface.ifa_name)
                #if os(Linux)
                let validName = (name == "en0" || name.hasPrefix("eth") || name.hasPrefix("enp"))
                #else
                let validName = (name == "en0")
                #endif
                if validName {
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    var addrCopy = addr.pointee
                    getnameinfo(&addrCopy, socklen_t(MemoryLayout<sockaddr_in>.size), &hostname, socklen_t(hostname.count), nil, socklen_t(0), NI_NUMERICHOST)
                    address = String(cString: hostname)
                    break
                }
            }
        }
        freeifaddrs(ifaddrsPtr)
        return address
    }
}
