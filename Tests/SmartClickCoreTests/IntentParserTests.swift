import XCTest
@testable import SmartClickCore

final class IntentParserTests: XCTestCase {
    func testEnglishIntents() {
        XCTAssertEqual(IntentParser.parse("volume up please", language: "en"), .volumeUp)
        XCTAssertEqual(IntentParser.parse("turn down the volume", language: "en"), .volumeDown)
        XCTAssertEqual(IntentParser.parse("mute the sound", language: "en"), .mute)
        XCTAssertEqual(IntentParser.parse("go home", language: "en"), .home)
        XCTAssertEqual(IntentParser.parse("channel up", language: "en"), .channelUp)
        XCTAssertEqual(IntentParser.parse("channel down", language: "en"), .channelDown)
        XCTAssertEqual(IntentParser.parse("open youtube", language: "en"), .openApp("youtube"))
        XCTAssertEqual(IntentParser.parse("open netflix", language: "en"), .openApp("netflix"))
        XCTAssertEqual(IntentParser.parse("unknown command here", language: "en"), .unknown("unknown command here"))
    }

    func testVietnameseIntents() {
        XCTAssertEqual(IntentParser.parse("tăng âm lượng lên", language: "vi"), .volumeUp)
        XCTAssertEqual(IntentParser.parse("to lên", language: "vi"), .volumeUp)
        XCTAssertEqual(IntentParser.parse("giảm âm lượng", language: "vi"), .volumeDown)
        XCTAssertEqual(IntentParser.parse("nhỏ xuống", language: "vi"), .volumeDown)
        XCTAssertEqual(IntentParser.parse("tắt tiếng", language: "vi"), .mute)
        XCTAssertEqual(IntentParser.parse("về trang chủ", language: "vi"), .home)
        XCTAssertEqual(IntentParser.parse("màn hình chính", language: "vi"), .home)
        XCTAssertEqual(IntentParser.parse("kênh lên", language: "vi"), .channelUp)
        XCTAssertEqual(IntentParser.parse("kênh xuống", language: "vi"), .channelDown)
        XCTAssertEqual(IntentParser.parse("mở youtube xem phim", language: "vi"), .openApp("youtube"))
        XCTAssertEqual(IntentParser.parse("mở netflix", language: "vi"), .openApp("netflix"))
        XCTAssertEqual(IntentParser.parse("xin chào bạn", language: "vi"), .unknown("xin chào bạn"))
    }
}
