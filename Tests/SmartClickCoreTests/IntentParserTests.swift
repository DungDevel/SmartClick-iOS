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
        XCTAssertEqual(IntentParser.parse("open spotify", language: "en"), .openApp("spotify"))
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
        XCTAssertEqual(IntentParser.parse("mở spotify", language: "vi"), .openApp("spotify"))
        XCTAssertEqual(IntentParser.parse("xin chào bạn", language: "vi"), .unknown("xin chào bạn"))
        XCTAssertEqual(IntentParser.parse("tăng âm lượng cho tôi", language: "vi"), .volumeUp)
        XCTAssertEqual(IntentParser.parse("tăng âm lượng nhạc", language: "vi"), .volumeUp)
        XCTAssertEqual(IntentParser.parse("đừng tắt tiếng", language: "vi"), .unknown("đừng tắt tiếng"))
    }

    func testCompoundSearchAndSearchIntents() {
        XCTAssertEqual(IntentParser.parse("mở youtube và tìm home alone", language: "vi"), .openAppAndSearch(app: "youtube", query: "home alone"))
        XCTAssertEqual(IntentParser.parse("tìm không lối thoát", language: "vi"), .search("không lối thoát"))
        XCTAssertEqual(IntentParser.parse("open netflix and search for interstellar", language: "en"), .openAppAndSearch(app: "netflix", query: "interstellar"))
        XCTAssertEqual(IntentParser.parse("search for avatar", language: "en"), .search("avatar"))
        XCTAssertEqual(IntentParser.parse("đừng mở Netflix", language: "vi"), .unknown("đừng mở Netflix"))
        XCTAssertEqual(IntentParser.parse("Mở Netflix và tìm kiếm cho tôi phim Spiderman", language: "vi"), .openAppAndSearch(app: "netflix", query: "Spiderman"))
        XCTAssertEqual(IntentParser.parse("đừng mở Netflix và tìm Spiderman", language: "vi"), .unknown("đừng mở Netflix và tìm Spiderman"))
        XCTAssertEqual(IntentParser.parse("search for The Lego Movie", language: "en"), .search("The Lego Movie"))
    }

    func testParseAllMultiCommands() {
        let r1 = IntentParser.parseAll("Mở kênh VTV2 và tăng âm lượng lên 7 lần", language: "vi")
        XCTAssertEqual(r1, [
            ParsedIntent(intent: .openChannel("VTV2"), count: 1),
            ParsedIntent(intent: .volumeUp, count: 7)
        ])

        let r2 = IntentParser.parseAll("giảm âm lượng ba lần rồi tắt tiếng", language: "vi")
        XCTAssertEqual(r2, [
            ParsedIntent(intent: .volumeDown, count: 3),
            ParsedIntent(intent: .mute, count: 1)
        ])

        let r3 = IntentParser.parseAll("tìm phim Tom và Jerry", language: "vi")
        XCTAssertEqual(r3, [
            ParsedIntent(intent: .search("Tom và Jerry"), count: 1)
        ])

        let r4 = IntentParser.parseAll("đừng tăng âm lượng", language: "vi")
        XCTAssertEqual(r4, [
            ParsedIntent(intent: .unknown("đừng tăng âm lượng"), count: 1)
        ])

        let r5 = IntentParser.parseAll("volume up 5 times and go home", language: "en")
        XCTAssertEqual(r5, [
            ParsedIntent(intent: .volumeUp, count: 5),
            ParsedIntent(intent: .home, count: 1)
        ])
    }

    func testParseAllSearchMixedWithOtherCommands() {
        XCTAssertEqual(IntentParser.parseAll("tăng âm lượng và tìm phim Spiderman", language: "vi"), [
            ParsedIntent(intent: .volumeUp),
            ParsedIntent(intent: .search("Spiderman"))
        ])
        XCTAssertEqual(IntentParser.parseAll("Mở YouTube và tìm phim Spiderman rồi tăng âm lượng 5 lần", language: "vi"), [
            ParsedIntent(intent: .openAppAndSearch(app: "youtube", query: "Spiderman")),
            ParsedIntent(intent: .volumeUp, count: 5)
        ])
        XCTAssertEqual(IntentParser.parseAll("đừng tăng âm lượng và tắt tiếng", language: "vi"), [
            ParsedIntent(intent: .unknown("đừng tăng âm lượng và tắt tiếng"))
        ])
        XCTAssertEqual(IntentParser.parse("hãy đừng mở Netflix và tìm Spiderman", language: "vi"),
                       .unknown("hãy đừng mở Netflix và tìm Spiderman"))
    }

    func testNegationHandling() {
        // Negated commands should return .unknown instead of executing the command
        XCTAssertEqual(IntentParser.parse("không tăng âm lượng", language: "vi"), .unknown("không tăng âm lượng"))
        XCTAssertEqual(IntentParser.parse("do not turn up volume", language: "en"), .unknown("do not turn up volume"))
    }

    func testUnsupportedCommandsReturnUnknown() {
        // Power off, input change etc. not supported by iOS VoiceIntent -> return .unknown
        XCTAssertEqual(IntentParser.parse("tắt tivi", language: "vi"), .unknown("tắt tivi"))
        XCTAssertEqual(IntentParser.parse("switch input source", language: "en"), .unknown("switch input source"))
    }

    func testChannelIntents() {
        XCTAssertEqual(IntentParser.parse("mở kênh VTV2", language: "vi"), .openChannel("VTV2"))
        XCTAssertEqual(IntentParser.parse("mở kênh số 12", language: "vi"), .openChannel("12"))
        XCTAssertEqual(IntentParser.parse("đừng mở kênh VTV2", language: "vi"), .unknown("đừng mở kênh VTV2"))
        XCTAssertEqual(IntentParser.parse("kênh tiếp theo", language: "vi"), .channelUp)
        XCTAssertEqual(IntentParser.parse("open channel VTV2", language: "en"), .openChannel("VTV2"))
    }

    func testBackIntents() {
        XCTAssertEqual(IntentParser.parse("quay lại", language: "vi"), .back)
        XCTAssertEqual(IntentParser.parse("go back", language: "en"), .back)
        XCTAssertEqual(IntentParser.parse("đừng quay lại", language: "vi"), .unknown("đừng quay lại"))
        XCTAssertEqual(IntentParser.parseAll("quay lại rồi tăng âm lượng", language: "vi"), [
            ParsedIntent(intent: .back),
            ParsedIntent(intent: .volumeUp)
        ])
    }
}
// Note on omitted Android test cases: Power off, input switching, and device settings are omitted because iOS VoiceIntent enum does not currently support power/input control commands; they correctly return .unknown without guessing.
