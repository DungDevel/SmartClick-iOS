import XCTest
@testable import SmartClickCore

final class RokuTests: XCTestCase {
    func testRokuUrlBuilder() {
        XCTAssertEqual(RokuUrlBuilder.deviceInfoUrl(ip: "192.168.1.50")?.absoluteString, "http://192.168.1.50:8060/query/device-info")
        XCTAssertEqual(RokuUrlBuilder.appsUrl(ip: "192.168.1.50")?.absoluteString, "http://192.168.1.50:8060/query/apps")
        XCTAssertEqual(RokuUrlBuilder.keypressUrl(ip: "192.168.1.50", key: "Home")?.absoluteString, "http://192.168.1.50:8060/keypress/Home")
        XCTAssertEqual(RokuUrlBuilder.launchUrl(ip: "192.168.1.50", appId: "837")?.absoluteString, "http://192.168.1.50:8060/launch/837")

        XCTAssertTrue(RokuUrlBuilder.isLocalIp("192.168.1.100"))
        XCTAssertTrue(RokuUrlBuilder.isLocalIp("10.0.0.5"))
        XCTAssertTrue(RokuUrlBuilder.isLocalIp("127.0.0.1"))
        XCTAssertFalse(RokuUrlBuilder.isLocalIp("8.8.8.8"))
    }

    func testRokuKeyMapper() {
        XCTAssertEqual(RokuKeyMapper.mapCommand(.volumeUp), "VolumeUp")
        XCTAssertEqual(RokuKeyMapper.mapCommand(.volumeDown), "VolumeDown")
        XCTAssertEqual(RokuKeyMapper.mapCommand(.mute), "VolumeMute")
        XCTAssertEqual(RokuKeyMapper.mapCommand(.home), "Home")
        XCTAssertEqual(RokuKeyMapper.mapCommand(.ok), "Select")
        XCTAssertEqual(RokuKeyMapper.mapCommand(.back), "Back")
        XCTAssertEqual(RokuKeyMapper.mapCommand(.numpad(5)), "Lit_5")
        XCTAssertEqual(RokuKeyMapper.mapCommand(.play), "Play")
        XCTAssertEqual(RokuKeyMapper.mapCommand(.pause), "Play")
        XCTAssertEqual(RokuKeyMapper.mapCommand(.rewind), "Rev")
        XCTAssertEqual(RokuKeyMapper.mapCommand(.fastForward), "Fwd")
        XCTAssertEqual(RokuKeyMapper.mapCommand(.input), "InputTuner")
    }

    func testRokuXmlParser() {
        let deviceInfoXml = """
        <device-info>
            <udn>uuid:1234</udn>
            <model-name>Roku Express</model-name>
            <user-device-name>Living Room Roku</user-device-name>
        </device-info>
        """
        XCTAssertEqual(RokuXmlParser.parseDeviceInfoName(deviceInfoXml), "Living Room Roku")

        let appsXml = """
        <apps>
            <app id="837" type="appl" version="1.0.0">YouTube</app>
            <app id="12" type="appl" version="2.0.0">Netflix</app>
        </apps>
        """
        let apps = RokuXmlParser.parseApps(appsXml)
        XCTAssertEqual(apps.count, 2)
        XCTAssertEqual(apps[0].appId, "837")
        XCTAssertEqual(apps[0].name, "YouTube")
        XCTAssertEqual(apps[1].appId, "12")
        XCTAssertEqual(apps[1].name, "Netflix")
    }
}
