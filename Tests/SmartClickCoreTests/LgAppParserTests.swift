import XCTest
@testable import SmartClickCore

final class LgAppParserTests: XCTestCase {
    func testParseListApps() {
        let sampleJson = """
        {
          "type": "response",
          "id": "list_apps_0",
          "payload": {
            "apps": [
              {
                "id": "youtube.logan",
                "title": "YouTube",
                "icon": "http://example.com/icon.png"
              },
              {
                "id": "netflix",
                "title": "Netflix"
              }
            ]
          }
        }
        """

        let apps = LgAppParser.parseListAppsResponse(sampleJson)
        XCTAssertEqual(apps.count, 2)
        XCTAssertEqual(apps[0].appId, "youtube.logan")
        XCTAssertEqual(apps[0].title, "YouTube")
        XCTAssertEqual(apps[1].appId, "netflix")
        XCTAssertEqual(apps[1].title, "Netflix")
    }

    func testBuildLaunchAppRequest() {
        let req = LgMessageBuilder.buildLaunchAppRequest(appId: "youtube.logan", id: "launch_1")
        XCTAssertNotNil(req)

        guard let data = req?.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            XCTFail("Invalid JSON")
            return
        }

        XCTAssertEqual(json["type"] as? String, "request")
        XCTAssertEqual(json["id"] as? String, "launch_1")
        XCTAssertEqual(json["uri"] as? String, "ssap://system.launcher/launch")

        let payload = json["payload"] as? [String: Any]
        XCTAssertEqual(payload?["id"] as? String, "youtube.logan")
    }

    func testLaunchResponseSuccessAndFailure() {
        let successJson = """
        {
          "type": "response",
          "id": "launch_1",
          "payload": {
            "returnValue": true
          }
        }
        """
        guard let data = successJson.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            XCTFail("Invalid success JSON")
            return
        }
        XCTAssertEqual(json["type"] as? String, "response")
        XCTAssertEqual(json["id"] as? String, "launch_1")
        let payload = json["payload"] as? [String: Any]
        XCTAssertEqual(payload?["returnValue"] as? Bool, true)

        let errorJson = """
        {
          "type": "error",
          "id": "launch_1",
          "error": "App not found"
        }
        """
        guard let errData = errorJson.data(using: .utf8),
              let errJson = try? JSONSerialization.jsonObject(with: errData) as? [String: Any] else {
            XCTFail("Invalid error JSON")
            return
        }
        XCTAssertEqual(errJson["type"] as? String, "error")
        XCTAssertEqual(errJson["id"] as? String, "launch_1")
        XCTAssertEqual(errJson["error"] as? String, "App not found")
    }
}
