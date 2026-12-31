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

        // bytes=-N (last N bytes)
        let lastRange = HttpRequestParser.parseRange("bytes=-50", totalSize: 1000)
        XCTAssertNotNil(lastRange)
        XCTAssertEqual(lastRange?.start, 950)
        XCTAssertEqual(lastRange?.end, 999)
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

    func testOutOfrangeReturns416() {
        let resp = HttpRequestParser.makeRangeResponse(totalSize: 10, rangeHeader: "bytes=50-100")
        XCTAssertEqual(resp.statusCode, 416)
    }

    func testEmptyFileHandling() {
        let resp = HttpRequestParser.makeRangeResponse(totalSize: 0, rangeHeader: nil)
        XCTAssertEqual(resp.statusCode, 200)
        XCTAssertEqual(resp.contentLength, 0)

        let respRange = HttpRequestParser.makeRangeResponse(totalSize: 0, rangeHeader: "bytes=0-10")
        XCTAssertEqual(respRange.statusCode, 416)
    }
}
