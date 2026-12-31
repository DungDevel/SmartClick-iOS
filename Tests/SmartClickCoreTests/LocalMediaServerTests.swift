import XCTest
@testable import SmartClickCore

final class LocalMediaServerTests: XCTestCase {
    func testServerStartAndStop() {
        let server = LocalMediaServer.shared
        server.stopServer()
        let url = server.startServer(filePath: "/dummy/path.mp4", port: 8080)
        if let url = url {
            XCTAssertTrue(url.contains("/cast/"))
            XCTAssertTrue(url.contains("8080"))
            XCTAssertTrue(server.isRunning)

            let activeUrl = server.getActiveMediaUrl()
            XCTAssertEqual(activeUrl, url)
        } else {
            XCTAssertFalse(server.isRunning)
        }

        server.stopServer()
        XCTAssertFalse(server.isRunning)
        XCTAssertNil(server.getActiveMediaUrl())
    }

    func testChunkingAndReassembling() {
        let originalString = "Hello world! This is a test file for chunked streaming in LocalMediaServer."
        let fileData = originalString.data(using: .utf8)!
        let tempDir = FileManager.default.temporaryDirectory
        let fileUrl = tempDir.appendingPathComponent("chunk_test_\(UUID().uuidString).txt")
        try? fileData.write(to: fileUrl)
        defer { try? FileManager.default.removeItem(at: fileUrl) }

        guard let handle = try? FileHandle(forReadingFrom: fileUrl) else {
            XCTFail("Failed to open file handle")
            return
        }
        defer { handle.closeFile() }

        var reassembledData = Data()
        var remaining = fileData.count
        while remaining > 0 {
            if let chunk = LocalMediaServer.readChunk(fileHandle: handle, remainingBytes: remaining, chunkSize: 10) {
                if chunk.isEmpty { break }
                reassembledData.append(chunk)
                remaining -= chunk.count
            } else {
                break
            }
        }

        XCTAssertEqual(reassembledData, fileData)
        XCTAssertEqual(String(data: reassembledData, encoding: .utf8), originalString)
    }
}
