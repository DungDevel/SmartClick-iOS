import XCTest
@testable import SmartClickCore

final class IntentParserTests: XCTestCase {
    func testEnglishIntents() {
        XCTAssertEqual(IntentParser.parse("volume up please", language: "en"), .volumeUp)
        XCTAssertEqual(IntentParser.parse("open youtube", language: "en"), .openApp("youtube"))
        XCTAssertEqual(IntentParser.parse("go home", language: "en"), .home)
    }

    func testVietnameseIntents() {
        XCTAssertEqual(IntentParser.parse("tăng âm lượng lên", language: "vi"), .volumeUp)
        XCTAssertEqual(IntentParser.parse("mở youtube xem phim", language: "vi"), .openApp("youtube"))
        XCTAssertEqual(IntentParser.parse("về trang chủ", language: "vi"), .home)
    }
}
