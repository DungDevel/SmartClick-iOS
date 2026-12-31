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
            self.isRunning = false
            return nil
        }

        #if os(Linux)
        self.activeFilePath = filePath
        self.randomUUID = UUID().uuidString
        self.port = port
        self.isRunning = true
        return "http://\(wifiIp):\(port)/cast/\(randomUUID)/media"
        #elseif canImport(Network)
        do {
            let parameters = NWParameters.tcp
            guard let nwPort = NWEndpoint.Port(rawValue: port) else {
                self.isRunning = false
                return nil
            }
            let listener = try NWListener(using: parameters, on: nwPort)

            self.activeFilePath = filePath
            self.randomUUID = UUID().uuidString
            self.port = port

            let semaphore = DispatchSemaphore(value: 0)
            final class StateBox: @unchecked Sendable {
                var isReady: Bool = false
            }
            let stateBox = StateBox()

            listener.stateUpdateHandler = { newState in
                switch newState {
                case .ready:
                    stateBox.isReady = true
                    semaphore.signal()
                case .failed(_), .cancelled, .waiting:
                    stateBox.isReady = false
                    semaphore.signal()
                default:
                    break
                }
            }

            listener.newConnectionHandler = { [weak self] connection in
                self?.handleConnection(connection)
            }

            listener.start(queue: DispatchQueue(label: "com.smartclick.httpserver"))

            let timeoutResult = semaphore.wait(timeout: .now() + 2.0)
            if timeoutResult == .timedOut || !stateBox.isReady {
                listener.cancel()
                self.isRunning = false
                self.activeFilePath = nil
                return nil
            }

            self.listener = listener
            self.isRunning = true
            return "http://\(wifiIp):\(port)/cast/\(randomUUID)/media"
        } catch {
            print("Failed to start NWListener: \(error)")
            self.isRunning = false
            self.activeFilePath = nil
            return nil
        }
        #else
        self.isRunning = false
        return nil
        #endif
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

    public static func makeHttpResponseHeaders(statusCode: Int, statusMessage: String, contentType: String, contentLength: Int, contentRange: String?, isVideo: Bool = false) -> String {
        let transferMode = isVideo ? "Streaming" : "Interactive"
        return "HTTP/1.1 \(statusCode) \(statusMessage)\r\n" +
              "Content-Type: \(contentType)\r\n" +
              "Content-Length: \(contentLength)\r\n" +
              (contentRange != nil ? "Content-Range: \(contentRange!)\r\n" : "") +
              "Accept-Ranges: bytes\r\n" +
              "transferMode.dlna.org: \(transferMode)\r\n" +
              "contentFeatures.dlna.org: DLNA.ORG_OP=01;DLNA.ORG_CI=0;DLNA.ORG_FLAGS=01700000000000000000000000000000\r\n" +
              "Connection: close\r\n\r\n"
    }

    public static func readChunk(fileHandle: FileHandle, remainingBytes: Int, chunkSize: Int = 256 * 1024) -> Data? {
        let bytesToRead = min(remainingBytes, chunkSize)
        guard bytesToRead > 0 else { return Data() }
        do {
            return try fileHandle.read(upToCount: bytesToRead)
        } catch {
            return nil
        }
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
                guard !filePath.isEmpty, FileManager.default.fileExists(atPath: filePath) else {
                    let notFound = "HTTP/1.1 404 Not Found\r\nConnection: close\r\n\r\n"
                    connection.send(content: notFound.data(using: .utf8), completion: .contentProcessed({ _ in connection.cancel() }))
                    return
                }

                let lowerPath = filePath.lowercased()
                let isVideo = lowerPath.hasSuffix(".mp4")
                let contentType = isVideo ? "video/mp4" : "image/jpeg"

                let fileURL = URL(fileURLWithPath: filePath)
                guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
                    let notFound = "HTTP/1.1 404 Not Found\r\nConnection: close\r\n\r\n"
                    connection.send(content: notFound.data(using: .utf8), completion: .contentProcessed({ _ in connection.cancel() }))
                    return
                }

                let fileSize: Int
                do {
                    let attrs = try FileManager.default.attributesOfItem(atPath: filePath)
                    fileSize = (attrs[.size] as? NSNumber)?.intValue ?? 0
                } catch {
                    fileSize = 0
                }

                let rangeResponse = HttpRequestParser.makeRangeResponse(totalSize: fileSize, rangeHeader: httpRequest.rangeHeader)
                let headers = LocalMediaServer.makeHttpResponseHeaders(
                    statusCode: rangeResponse.statusCode,
                    statusMessage: rangeResponse.statusMessage,
                    contentType: contentType,
                    contentLength: rangeResponse.contentLength,
                    contentRange: rangeResponse.contentRange,
                    isVideo: isVideo
                )

                let headersData = headers.data(using: .utf8)!

                if httpRequest.method.uppercased() == "HEAD" || rangeResponse.contentLength == 0 {
                    fileHandle.closeFile()
                    connection.send(content: headersData, completion: .contentProcessed({ _ in
                        connection.cancel()
                    }))
                    return
                }

                connection.send(content: headersData, completion: .contentProcessed { error in
                    guard error == nil else {
                        fileHandle.closeFile()
                        connection.cancel()
                        return
                    }

                    do {
                        try fileHandle.seek(toOffset: UInt64(rangeResponse.startOffset))
                    } catch {
                        fileHandle.closeFile()
                        connection.cancel()
                        return
                    }

                    var remainingBytes = rangeResponse.contentLength

                    func sendNextChunk() {
                        guard remainingBytes > 0 else {
                            fileHandle.closeFile()
                            connection.cancel()
                            return
                        }

                        let chunkSize = 256 * 1024
                        let toRead = min(remainingBytes, chunkSize)

                        guard let chunkData = LocalMediaServer.readChunk(fileHandle: fileHandle, remainingBytes: toRead, chunkSize: chunkSize), !chunkData.isEmpty else {
                            fileHandle.closeFile()
                            connection.cancel()
                            return
                        }

                        remainingBytes -= chunkData.count

                        connection.send(content: chunkData, completion: .contentProcessed { sendError in
                            guard sendError == nil else {
                                fileHandle.closeFile()
                                connection.cancel()
                                return
                            }
                            sendNextChunk()
                        })
                    }

                    sendNextChunk()
                })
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
