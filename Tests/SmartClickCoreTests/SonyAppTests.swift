import XCTest
@testable import SmartClickCore

final class SonyAppTests: XCTestCase {
    func testRequests() {
        let reqList = SonyAppMessageBuilder.buildGetApplicationListRequest()
        XCTAssertTrue(reqList.contains("getApplicationList"))
        XCTAssertTrue(reqList.contains("60"))

        let reqLaunch = SonyAppMessageBuilder.buildSetActiveAppRequest(uri: "com.netflix.ninja")
        XCTAssertNotNil(reqLaunch)
        XCTAssertTrue(reqLaunch!.contains("setActiveApp"))
        XCTAssertTrue(reqLaunch!.contains("com.netflix.ninja"))
    }

    func testUriEscapingWithQuotesAndBackslashes() {
        let uri = "com.app.test?q=\"hello\"\\world"
        let req = SonyAppMessageBuilder.buildSetActiveAppRequest(uri: uri)
        XCTAssertNotNil(req)
        XCTAssertTrue(req!.contains("\\\"hello\\\""))
        XCTAssertTrue(req!.contains("\\\\world"))
    }

    func testParseApplicationList() {
        let jsonStr = "{\"result\":[[{\"title\":\"Netflix\",\"uri\":\"com.netflix.ninja\",\"icon\":\"http://icon\"}]],\"id\":60}"
        let apps = SonyAppMessageBuilder.parseApplicationList(jsonString: jsonStr)
        XCTAssertEqual(apps.count, 1)
        XCTAssertEqual(apps[0].title, "Netflix")
        XCTAssertEqual(apps[0].uri, "com.netflix.ninja")

        // Error response
        let errorJson = "{\"error\":[404,\"Not Found\"],\"id\":60}"
        let errorApps = SonyAppMessageBuilder.parseApplicationList(jsonString: errorJson)
        XCTAssertTrue(errorApps.isEmpty)

        // Garbage data
        let garbage = "not a json"
        let garbageApps = SonyAppMessageBuilder.parseApplicationList(jsonString: garbage)
        XCTAssertTrue(garbageApps.isEmpty)
    }

    func testAppMatching() {
        let apps = [
            SonyAppInfo(title: "Apple TV", uri: "appletv", icon: ""),
            SonyAppInfo(title: "Apple TV+ Kids", uri: "appletv_kids", icon: "")
        ]

        let matched = SonyAppMessageBuilder.matchApp(apps: apps, targetName: "Apple TV")
        XCTAssertNotNil(matched)
        XCTAssertEqual(matched?.title, "Apple TV")

        let unmatched = SonyAppMessageBuilder.matchApp(apps: apps, targetName: "Apple TV+")
        XCTAssertNil(unmatched)

        let kidsMatch = SonyAppMessageBuilder.matchApp(apps: apps, targetName: "Apple TV+ Kids")
        XCTAssertNotNil(kidsMatch)
        XCTAssertEqual(kidsMatch?.title, "Apple TV+ Kids")
    }
}
