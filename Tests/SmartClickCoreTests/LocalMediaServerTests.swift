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

    func testMakeHttpResponseHeadMethod() {
        let fileData = "0123456789ABCDEF".data(using: .utf8)!
        let response = LocalMediaServer.makeHttpResponse(method: "HEAD", fileData: fileData, rangeHeader: nil, contentType: "image/jpeg")

        let responseString = String(data: response, encoding: .utf8)!
        XCTAssertTrue(responseString.contains("Content-Length: 16"))
        XCTAssertFalse(responseString.contains("0123456789ABCDEF"))
    }

    func testMakeHttpResponseGetNoRange() {
        let fileData = "0123456789ABCDEF".data(using: .utf8)!
        let response = LocalMediaServer.makeHttpResponse(method: "GET", fileData: fileData, rangeHeader: nil, contentType: "image/jpeg")

        let responseString = String(data: response, encoding: .utf8)!
        XCTAssertTrue(responseString.contains("Content-Length: 16"))
        XCTAssertTrue(responseString.hasSuffix("0123456789ABCDEF"))
    }

    func testMakeHttpResponseGetRangeBytes2To5() {
        let fileData = "0123456789ABCDEF".data(using: .utf8)!
        let response = LocalMediaServer.makeHttpResponse(method: "GET", fileData: fileData, rangeHeader: "bytes=2-5", contentType: "image/jpeg")

        let responseString = String(data: response, encoding: .utf8)!
        XCTAssertTrue(responseString.contains("HTTP/1.1 206 Partial Content"))
        XCTAssertTrue(responseString.contains("Content-Range: bytes 2-5/16"))
        XCTAssertTrue(responseString.contains("Content-Length: 4"))
        XCTAssertTrue(responseString.hasSuffix("2345"))
    }
}
