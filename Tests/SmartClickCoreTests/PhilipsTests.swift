import XCTest
@testable import SmartClickCore

final class PhilipsTests: XCTestCase {
    func testUrlsAndBody() {
        XCTAssertEqual(PhilipsMessageBuilder.inputKeyUrl(ip: "192.168.1.10")?.absoluteString, "http://192.168.1.10:1925/1/input/key")
        XCTAssertEqual(PhilipsMessageBuilder.systemUrl(ip: "192.168.1.10")?.absoluteString, "http://192.168.1.10:1925/1/system")

        let bodyData = PhilipsMessageBuilder.inputKeyBody(key: "VolumeUp")
        XCTAssertNotNil(bodyData)
        if let data = bodyData,
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: String] {
            XCTAssertEqual(json["key"], "VolumeUp")
        } else {
            XCTFail("Failed to serialize or parse Philips input key body")
        }
    }

    func testKeyMapper() {
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.power), "Standby")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.volumeUp), "VolumeUp")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.volumeDown), "VolumeDown")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.mute), "Mute")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.channelUp), "ChannelStepUp")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.channelDown), "ChannelStepDown")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.dPadUp), "CursorUp")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.dPadDown), "CursorDown")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.dPadLeft), "CursorLeft")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.dPadRight), "CursorRight")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.ok), "Confirm")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.enter), "Confirm")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.back), "Back")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.home), "Home")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.menu), "Options")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.numpad(0)), "Digit0")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.numpad(9)), "Digit9")
        XCTAssertNil(PhilipsKeyMapper.mapCommand(.numpad(10)))
        XCTAssertNil(PhilipsKeyMapper.mapCommand(.numpad(-1)))
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.play), "PlayPause")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.pause), "Pause")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.rewind), "Rewind")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.fastForward), "FastForward")
        XCTAssertEqual(PhilipsKeyMapper.mapCommand(.input), "Source")
        XCTAssertNil(PhilipsKeyMapper.mapCommand(.delete))
    }

    func testSystemParsing() {
        // Valid JSON
        let validJson = "{\"name\":\"Living Room TV\",\"model\":\"55PUS7303\"}"
        let info = PhilipsDiscovery.parseSystemResponse(validJson.data(using: .utf8)!)
        XCTAssertNotNil(info)
        XCTAssertEqual(info?.name, "Living Room TV")
        XCTAssertEqual(info?.model, "55PUS7303")

        // Missing field (model)
        let missingJson = "{\"name\":\"TV\"}"
        XCTAssertNil(PhilipsDiscovery.parseSystemResponse(missingJson.data(using: .utf8)!))

        // Empty field
        let emptyJson = "{\"name\":\"\",\"model\":\"55\"}"
        XCTAssertNil(PhilipsDiscovery.parseSystemResponse(emptyJson.data(using: .utf8)!))

        // Garbage data
        let garbage = "not json"
        XCTAssertNil(PhilipsDiscovery.parseSystemResponse(garbage.data(using: .utf8)!))
    }
}
