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
        XCTAssertTrue(req != nil)
    }
}
