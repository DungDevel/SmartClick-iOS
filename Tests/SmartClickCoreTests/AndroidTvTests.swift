import XCTest
@testable import SmartClickCore

final class AndroidTvTests: XCTestCase {
    func testRemoteMessageEncodingDecoding() {
        let original = AndroidTvRemoteMessage(pingRequest: AndroidTvRemoteMessage.PingRequest())
        let data = original.serialized()
        let parsed = AndroidTvRemoteMessage.parse(from: data)
        XCTAssertEqual(parsed, original)

        let configMsg = AndroidTvRemoteMessage(configure: AndroidTvRemoteMessage.Configure(code: 100))
        let configData = configMsg.serialized()
        let configParsed = AndroidTvRemoteMessage.parse(from: configData)
        XCTAssertEqual(configParsed, configMsg)

        let keyMsg = AndroidTvRemoteMessage(keyInject: AndroidTvRemoteMessage.KeyInject(direction: 2, keyCode: 3))
        let keyData = keyMsg.serialized()
        let keyParsed = AndroidTvRemoteMessage.parse(from: keyData)
        XCTAssertEqual(keyParsed, keyMsg)
    }

    func testHandleIncomingMessage() {
        let pingMsg = AndroidTvRemoteMessage(pingRequest: AndroidTvRemoteMessage.PingRequest())
        let replyPing = AndroidTvRemoteMessage.handleIncomingMessage(pingMsg)
        XCTAssertNotNil(replyPing?.pingResponse)

        let cfgMsg = AndroidTvRemoteMessage(configure: AndroidTvRemoteMessage.Configure(code: 0))
        let replyCfg = AndroidTvRemoteMessage.handleIncomingMessage(cfgMsg)
        XCTAssertNotNil(replyCfg?.configure)

        let activeMsg = AndroidTvRemoteMessage(setActive: AndroidTvRemoteMessage.SetActive(active: 1))
        let replyActive = AndroidTvRemoteMessage.handleIncomingMessage(activeMsg)
        XCTAssertNotNil(replyActive?.setActive)
    }

    func testMalformedOrTruncatedMessageDoesNotCrash() {
        let garbage = Data([0xFF, 0xFE, 0xFD, 0x01, 0x02, 0x03])
        let parsed = AndroidTvRemoteMessage.parse(from: garbage)
        XCTAssertTrue(parsed == nil || parsed?.serialized().isEmpty == true)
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
