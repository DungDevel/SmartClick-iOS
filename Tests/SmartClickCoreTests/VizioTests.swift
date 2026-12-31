import XCTest
@testable import SmartClickCore

final class VizioTests: XCTestCase {
    func testVizioKeyMapping() {
        XCTAssertEqual(VizioKeyMapper.mapCommand(.volumeDown), VizioKeyMapper.VizioKey(codeset: 5, code: 0))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.volumeUp), VizioKeyMapper.VizioKey(codeset: 5, code: 1))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.muteOff), VizioKeyMapper.VizioKey(codeset: 5, code: 2))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.muteOn), VizioKeyMapper.VizioKey(codeset: 5, code: 3))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.mute), VizioKeyMapper.VizioKey(codeset: 5, code: 4))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.channelDown), VizioKeyMapper.VizioKey(codeset: 8, code: 0))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.channelUp), VizioKeyMapper.VizioKey(codeset: 8, code: 1))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.power), VizioKeyMapper.VizioKey(codeset: 11, code: 2))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.dPadDown), VizioKeyMapper.VizioKey(codeset: 3, code: 0))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.dPadLeft), VizioKeyMapper.VizioKey(codeset: 3, code: 1))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.ok), VizioKeyMapper.VizioKey(codeset: 3, code: 2))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.dPadRight), VizioKeyMapper.VizioKey(codeset: 3, code: 7))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.dPadUp), VizioKeyMapper.VizioKey(codeset: 3, code: 8))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.back), VizioKeyMapper.VizioKey(codeset: 4, code: 0))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.home), VizioKeyMapper.VizioKey(codeset: 4, code: 3))
        XCTAssertEqual(VizioKeyMapper.mapCommand(.menu), VizioKeyMapper.VizioKey(codeset: 4, code: 8))

        // Numpad 0-9
        for digit in 0...9 {
            let key = VizioKeyMapper.mapCommand(.numpad(digit))
            XCTAssertEqual(key?.codeset, 0)
            XCTAssertEqual(key?.code, 48 + digit)
        }
    }

    func testVizioMessageBuilder() {
        let startBody = VizioMessageBuilder.startPairingBody(deviceId: "Test", deviceName: "TestName")
        XCTAssertNotNil(startBody)

        let pairBody = VizioMessageBuilder.pairBody(deviceId: "Test", challengeType: 1, pin: "1234", pairingReqToken: 123)
        XCTAssertNotNil(pairBody)

        let cancelBody = VizioMessageBuilder.cancelPairingBody(deviceId: "Test")
        XCTAssertNotNil(cancelBody)

        let keyBody = VizioMessageBuilder.keyCommandBody(codeset: 5, code: 1)
        XCTAssertNotNil(keyBody)

        let successJson = "{\"STATUS\":{\"RESULT\":\"SUCCESS\"}}".data(using: .utf8)!
        XCTAssertTrue(VizioMessageBuilder.parseResponseStatus(successJson))

        let failJson = "{\"STATUS\":{\"RESULT\":\"FAIL\"}}".data(using: .utf8)!
        XCTAssertFalse(VizioMessageBuilder.parseResponseStatus(failJson))
    }
}
