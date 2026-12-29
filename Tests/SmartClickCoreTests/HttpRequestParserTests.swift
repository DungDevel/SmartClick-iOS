import XCTest
@testable import SmartClickCore

final class HttpRequestParserTests: XCTestCase {
    func testParseRequest() {
        let raw = "GET /cast/12345/media HTTP/1.1\r\nRange: bytes=0-1023\r\nConnection: keep-alive\r\n\r\n"
        let req = HttpRequestParser.parseRequest(raw)
        XCTAssertNotNil(req)
        XCTAssertEqual(req?.method, "GET")
        XCTAssertEqual(req?.path, "/cast/12345/media")
        XCTAssertEqual(req?.rangeHeader, "bytes=0-1023")
    }

    func testParseRange() {
        let range = HttpRequestParser.parseRange("bytes=100-200", totalSize: 1000)
        XCTAssertNotNil(range)
        XCTAssertEqual(range?.start, 100)
        XCTAssertEqual(range?.end, 200)
    }

    func testMakeResponsePartial() {
        let dataCount = 25
        let resp = HttpRequestParser.makeRangeResponse(totalSize: dataCount, rangeHeader: "bytes=0-4")
        XCTAssertEqual(resp.statusCode, 206)
        XCTAssertEqual(resp.contentRange, "bytes 0-4/25")
        XCTAssertEqual(resp.startOffset, 0)
        XCTAssertEqual(resp.endOffset, 4)
        XCTAssertEqual(resp.contentLength, 5)
    }
}
