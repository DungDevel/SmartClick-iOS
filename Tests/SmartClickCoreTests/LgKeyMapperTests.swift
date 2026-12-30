import XCTest
@testable import SmartClickCore

final class LgKeyMapperTests: XCTestCase {
    func testLgKeyMapping() {
        let volUp = LgKeyMapper.mapCommand(.volumeUp)
        XCTAssertEqual(volUp.uri, "ssap://audio/volumeUp")

        let dpadUp = LgKeyMapper.mapCommand(.dPadUp)
        XCTAssertEqual(dpadUp.pointerKey, "UP")
    }

    func testLgNumpadMapping() {
        for digit in 0...9 {
            let mapping = LgKeyMapper.mapCommand(.numpad(digit))
            XCTAssertEqual(mapping.pointerKey, String(digit))
        }
        let mapping10 = LgKeyMapper.mapCommand(.numpad(10))
        XCTAssertNil(mapping10.pointerKey)
        XCTAssertNil(mapping10.uri)
        XCTAssertNil(mapping10.rawPayload)

        let mappingNeg = LgKeyMapper.mapCommand(.numpad(-1))
        XCTAssertNil(mappingNeg.pointerKey)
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
