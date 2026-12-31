import XCTest
@testable import SmartClickCore

final class AndroidTvTests: XCTestCase {
    func testExactByteSequences() {
        // key VOLUME_UP SHORT (keyCode=24, direction=3) -> 52 04 08 18 10 03
        let keyMsg = AndroidTvRemoteMessage(keyInject: AndroidTvRemoteMessage.KeyInject(keyCode: 24, direction: 3))
        let keyData = keyMsg.serialized()
        let expectedKeyBytes: [UInt8] = [0x52, 0x04, 0x08, 0x18, 0x10, 0x03]
        XCTAssertEqual(keyData, Data(expectedKeyBytes))
        XCTAssertEqual(AndroidTvRemoteMessage.parse(from: keyData), keyMsg)

        // ping_request val1=25 -> 42 02 08 19
        let prMsg = AndroidTvRemoteMessage(pingRequest: AndroidTvRemoteMessage.PingRequest(val1: 25))
        let prData = prMsg.serialized()
        let expectedPrBytes: [UInt8] = [0x42, 0x02, 0x08, 0x19]
        XCTAssertEqual(prData, Data(expectedPrBytes))
        XCTAssertEqual(AndroidTvRemoteMessage.parse(from: prData), prMsg)

        // ping_response val1=25 -> 4a 02 08 19
        let presMsg = AndroidTvRemoteMessage(pingResponse: AndroidTvRemoteMessage.PingResponse(val1: 25))
        let presData = presMsg.serialized()
        let expectedPresBytes: [UInt8] = [0x4a, 0x02, 0x08, 0x19]
        XCTAssertEqual(presData, Data(expectedPresBytes))
        XCTAssertEqual(AndroidTvRemoteMessage.parse(from: presData), presMsg)

        // set_active 611 -> 12 03 08 e3 04
        let saMsg = AndroidTvRemoteMessage(setActive: AndroidTvRemoteMessage.SetActive(active: 611))
        let saData = saMsg.serialized()
        let expectedSaBytes: [UInt8] = [0x12, 0x03, 0x08, 0xe3, 0x04]
        XCTAssertEqual(saData, Data(expectedSaBytes))
        XCTAssertEqual(AndroidTvRemoteMessage.parse(from: saData), saMsg)

        // start true -> c2 02 02 08 01
        let stMsg = AndroidTvRemoteMessage(start: AndroidTvRemoteMessage.Start(started: true))
        let stData = stMsg.serialized()
        let expectedStBytes: [UInt8] = [0xc2, 0x02, 0x02, 0x08, 0x01]
        XCTAssertEqual(stData, Data(expectedStBytes))
        XCTAssertEqual(AndroidTvRemoteMessage.parse(from: stData), stMsg)

        // configure 611 -> 0a 1c 08 e3 04 12 17 18 01 22 01 31 2a 09 61 74 76 72 65 6d 6f 74 65 32 05 31 2e 30 2e 30
        let di = AndroidTvRemoteMessage.DeviceInfo(unknown1: 1, unknown2: "1", packageName: "atvremote", appVersion: "1.0.0")
        let cfgMsg = AndroidTvRemoteMessage(configure: AndroidTvRemoteMessage.Configure(code1: 611, deviceInfo: di))
        let cfgData = cfgMsg.serialized()
        let expectedCfgBytes: [UInt8] = [
            0x0a, 0x1c, 0x08, 0xe3, 0x04, 0x12, 0x17, 0x18, 0x01, 0x22, 0x01, 0x31,
            0x2a, 0x09, 0x61, 0x74, 0x76, 0x72, 0x65, 0x6d, 0x6f, 0x74, 0x65, 0x32,
            0x05, 0x31, 0x2e, 0x30, 0x2e, 0x30
        ]
        XCTAssertEqual(cfgData, Data(expectedCfgBytes))
        XCTAssertEqual(AndroidTvRemoteMessage.parse(from: cfgData), cfgMsg)
    }

    func testHandleIncomingMessageResponses() {
        let pr = AndroidTvRemoteMessage(pingRequest: AndroidTvRemoteMessage.PingRequest(val1: 42))
        let replyPr = AndroidTvRemoteMessage.handleIncomingMessage(pr)
        XCTAssertEqual(replyPr?.pingResponse?.val1, 42)

        let cfg = AndroidTvRemoteMessage(configure: AndroidTvRemoteMessage.Configure(code1: 611))
        let replyCfg = AndroidTvRemoteMessage.handleIncomingMessage(cfg, configuredCode1: 611)
        XCTAssertNotNil(replyCfg?.configure)
        XCTAssertEqual(replyCfg?.configure?.code1, 611)
        XCTAssertEqual(replyCfg?.configure?.deviceInfo?.packageName, "atvremote")

        let sa = AndroidTvRemoteMessage(setActive: AndroidTvRemoteMessage.SetActive(active: 611))
        let replySa = AndroidTvRemoteMessage.handleIncomingMessage(sa, configuredCode1: 611)
        XCTAssertEqual(replySa?.setActive?.active, 611)

        let startMsg = AndroidTvRemoteMessage(start: AndroidTvRemoteMessage.Start(started: true))
        XCTAssertNil(AndroidTvRemoteMessage.handleIncomingMessage(startMsg))
    }

    func testMalformedOrTruncatedMessageDoesNotCrash() {
        let garbage = Data([0xFF, 0xFE, 0xFD, 0x01, 0x02, 0x03, 0x0a, 0xFF])
        let parsed = AndroidTvRemoteMessage.parse(from: garbage)
        XCTAssertTrue(parsed == nil || parsed?.serialized().isEmpty == true)
    }

    func testFramingBufferExcessiveLengthDoesNotCrash() {
        let buffer = AndroidTvProtobuf.AndroidTvFramingBuffer()
        buffer.append(Data([0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0x01, 0x01]))
        let msg = buffer.nextMessage()
        XCTAssertNil(msg)
    }

    func testAndroidTvKeyMapper() {
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.power), 26)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.volumeUp), 24)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.volumeDown), 25)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.mute), 164)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.home), 3)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.back), 4)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.dPadUp), 19)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.ok), 23)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.play), 126)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.pause), 127)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.rewind), 89)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.fastForward), 90)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.input), 178)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.numpad(0)), 7)
        XCTAssertEqual(AndroidTvKeyMapper.mapCommand(.numpad(9)), 16)
        XCTAssertNil(AndroidTvKeyMapper.mapCommand(.delete))
    }
}
