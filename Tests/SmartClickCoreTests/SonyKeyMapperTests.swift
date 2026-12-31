import XCTest
@testable import SmartClickCore

final class SonyKeyMapperTests: XCTestCase {
    func testSonyKeyMapping() {
        XCTAssertEqual(SonyKeyMapper.mapCommand(.power), "AAAAAQAAAAEAAAAVAw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.volumeUp), "AAAAAQAAAAEAAAASAw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.volumeDown), "AAAAAQAAAAEAAAATAw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.mute), "AAAAAQAAAAEAAAAUAw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.channelUp), "AAAAAQAAAAEAAAAQAw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.channelDown), "AAAAAQAAAAEAAAARAw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.dPadUp), "AAAAAQAAAAEAAAB0Aw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.dPadDown), "AAAAAQAAAAEAAAB1Aw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.dPadLeft), "AAAAAQAAAAEAAAA0Aw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.dPadRight), "AAAAAQAAAAEAAAAzAw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.ok), "AAAAAQAAAAEAAABlAw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.back), "AAAAAgAAAJcAAAAjAw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.home), "AAAAAQAAAAEAAABgAw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.menu), "AAAAAgAAAJcAAAA2Aw==")

        // Test unsupported media/input commands return nil on Sony
        XCTAssertNil(SonyKeyMapper.mapCommand(.play))
        XCTAssertNil(SonyKeyMapper.mapCommand(.pause))
        XCTAssertNil(SonyKeyMapper.mapCommand(.rewind))
        XCTAssertNil(SonyKeyMapper.mapCommand(.fastForward))
        XCTAssertNil(SonyKeyMapper.mapCommand(.input))

        // Test all 10 digits (0-9), ensure all 10 numbers are mapped and unique, with Num0 and Num6 as required
        var mappedCodes: [String] = []
        for digit in 0...9 {
            if let code = SonyKeyMapper.mapCommand(.numpad(digit)) {
                mappedCodes.append(code)
            }
        }
        XCTAssertEqual(mappedCodes.count, 10, "Must have exactly 10 digit codes")
        XCTAssertEqual(Set(mappedCodes).count, 10, "All 10 digit codes must be unique (không trùng)")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.numpad(0)), "AAAAAQAAAAEAAAAJAw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.numpad(6)), "AAAAAQAAAAEAAAAFAw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.numpad(1)), "AAAAAQAAAAEAAAAAAw==")
        XCTAssertEqual(SonyKeyMapper.mapCommand(.numpad(5)), "AAAAAQAAAAEAAAAEAw==")
    }
}
