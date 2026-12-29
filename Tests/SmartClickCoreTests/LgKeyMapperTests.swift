import XCTest
@testable import SmartClickCore

final class LgKeyMapperTests: XCTestCase {
    func testLgKeyMapping() {
        let volUp = LgKeyMapper.mapCommand(.volumeUp)
        XCTAssertEqual(volUp.uri, "ssap://audio/volumeUp")

        let dpadUp = LgKeyMapper.mapCommand(.dPadUp)
        XCTAssertEqual(dpadUp.pointerKey, "UP")
    }

    func testLgMessageBuilder() {
        let reg = LgMessageBuilder.buildRegisterMessage(clientKey: "test_key")
        XCTAssertNotNil(reg)
        XCTAssertTrue(reg!.contains("register"))
        XCTAssertTrue(reg!.contains("test_key"))

        let btn = LgMessageBuilder.buildPointerButtonPayload(name: "ENTER")
        XCTAssertEqual(btn, "type:button\nname:ENTER\n\n")

        let textReq = LgMessageBuilder.buildInsertTextRequest(text: "Hello", id: "1")
        XCTAssertNotNil(textReq)
        XCTAssertTrue(textReq!.contains("Hello"))
    }
}
