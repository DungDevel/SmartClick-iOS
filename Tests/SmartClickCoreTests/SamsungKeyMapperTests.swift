import XCTest
@testable import SmartClickCore

final class SamsungKeyMapperTests: XCTestCase {
    func testKeyMapping() {
        XCTAssertEqual(SamsungKeyMapper.mapCommand(.power), "KEY_POWER")
        XCTAssertEqual(SamsungKeyMapper.mapCommand(.volumeUp), "KEY_VOLUP")
        XCTAssertEqual(SamsungKeyMapper.mapCommand(.dPadUp), "KEY_UP")
        XCTAssertEqual(SamsungKeyMapper.mapCommand(.ok), "KEY_ENTER")
        XCTAssertEqual(SamsungKeyMapper.mapCommand(.numpad(5)), "KEY_5")
        XCTAssertEqual(SamsungKeyMapper.mapCommand(.play), "KEY_PLAY")
        XCTAssertEqual(SamsungKeyMapper.mapCommand(.pause), "KEY_PAUSE")
        XCTAssertEqual(SamsungKeyMapper.mapCommand(.rewind), "KEY_REWIND")
        XCTAssertEqual(SamsungKeyMapper.mapCommand(.fastForward), "KEY_FF")
        XCTAssertEqual(SamsungKeyMapper.mapCommand(.input), "KEY_SOURCE")
        XCTAssertNil(SamsungKeyMapper.mapCommand(.delete))
    }

    func testMessageBuilder() {
        let msg = SamsungMessageBuilder.buildKeyCommand(key: "KEY_ENTER")
        XCTAssertNotNil(msg)
        XCTAssertTrue(msg!.contains("KEY_ENTER"))
        XCTAssertTrue(msg!.contains("ms.remote.control"))
    }

    func testTextBuilder() {
        let emitMsg = SamsungMessageBuilder.buildTextEmitMessage()
        XCTAssertNotNil(emitMsg)
        XCTAssertTrue(emitMsg!.contains("custom.remote.textReceived"))

        let stringMsg = SamsungMessageBuilder.buildTextStringMessage(text: "Xin chào")
        XCTAssertNotNil(stringMsg)
        XCTAssertTrue(stringMsg!.contains("SendInputString"))
        XCTAssertTrue(stringMsg!.contains("DataOfCmd"))

        let endMsg = SamsungMessageBuilder.buildTextEndMessage()
        XCTAssertNotNil(endMsg)
        XCTAssertTrue(endMsg!.contains("SendInputEnd"))
    }
}
