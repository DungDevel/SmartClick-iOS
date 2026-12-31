import XCTest
@testable import SmartClickCore

final class PanasonicTests: XCTestCase {
    func testExactBodySample() {
        let soap = PanasonicMessageBuilder.sendKeySoap(keyEvent: "NRC_VOLUP-ONOFF")
        XCTAssertEqual(soap.soapAction, "\"urn:panasonic-com:service:p00NetworkControl:1#X_SendKey\"")
        let expectedBody = "<?xml version=\"1.0\" encoding=\"utf-8\"?><s:Envelope xmlns:s=\"http://schemas.xmlsoap.org/soap/envelope/\" s:encodingStyle=\"http://schemas.xmlsoap.org/soap/encoding/\"><s:Body><m:X_SendKey xmlns:m=\"urn:panasonic-com:service:p00NetworkControl:1\"><X_KeyEvent>NRC_VOLUP-ONOFF</X_KeyEvent></m:X_SendKey></s:Body></s:Envelope>"
        XCTAssertEqual(soap.body, expectedBody)

        let launchSoap = PanasonicMessageBuilder.launchAppSoap(appId: "0010000200000001")
        XCTAssertEqual(launchSoap.soapAction, "\"urn:panasonic-com:service:p00NetworkControl:1#X_LaunchApp\"")
        XCTAssertTrue(launchSoap.body.contains("X_LaunchApp"))
        XCTAssertTrue(launchSoap.body.contains("product_id=0010000200000001"))
    }

    func testKeyMapper() {
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.power), "NRC_POWER-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.volumeUp), "NRC_VOLUP-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.volumeDown), "NRC_VOLDOWN-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.mute), "NRC_MUTE-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.channelUp), "NRC_CH_UP-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.channelDown), "NRC_CH_DOWN-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.dPadUp), "NRC_UP-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.dPadDown), "NRC_DOWN-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.dPadLeft), "NRC_LEFT-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.dPadRight), "NRC_RIGHT-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.ok), "NRC_ENTER-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.back), "NRC_RETURN-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.home), "NRC_HOME-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.menu), "NRC_MENU-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.numpad(0)), "NRC_D0-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.numpad(9)), "NRC_D9-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.play), "NRC_PLAY-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.pause), "NRC_PAUSE-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.rewind), "NRC_REW-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.fastForward), "NRC_FF-ONOFF")
        XCTAssertEqual(PanasonicKeyMapper.mapCommand(.input), "NRC_CHG_INPUT-ONOFF")
        XCTAssertNil(PanasonicKeyMapper.mapCommand(.delete))
    }

    func testAppCatalog() {
        XCTAssertEqual(PanasonicAppCatalog.mapAppId("app:netflix"), "0010000200000001")
        XCTAssertEqual(PanasonicAppCatalog.mapAppId("app:youtube"), "0070000200180001")
        XCTAssertEqual(PanasonicAppCatalog.mapAppId("app:prime_video"), "0010000100180001")
        XCTAssertEqual(PanasonicAppCatalog.mapAppId("app:browser"), "0077777700160002")
        XCTAssertNil(PanasonicAppCatalog.mapAppId("app:unknown"))
    }

    func testSddDiscoveryParsing() {
        let unencryptedXml = "<root><device><serviceList><service><serviceId>urn:panasonic-com:service:p00NetworkControl:1</serviceId><controlURL>/nrc/control_0</controlURL><actionList><action><name>X_SendKey</name></action></actionList></service></serviceList></device></root>"
        XCTAssertEqual(PanasonicDiscovery.parseSddXml(unencryptedXml), .unencrypted)

        let encryptedXml = "<root><device><serviceList><service><actionList><action><name>X_SendKey</name></action><action><name>X_GetEncryptSessionId</name></action></actionList></service></serviceList></device></root>"
        XCTAssertEqual(PanasonicDiscovery.parseSddXml(encryptedXml), .encrypted)

        let garbageXml = "some random garbage or empty xml"
        XCTAssertEqual(PanasonicDiscovery.parseSddXml(garbageXml), .notPanasonic)
    }
}
