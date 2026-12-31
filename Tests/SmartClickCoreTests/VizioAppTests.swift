import XCTest
@testable import SmartClickCore

final class VizioAppTests: XCTestCase {
    func testVizioCatalogMapping() {
        XCTAssertEqual(VizioAppCatalog.mapAppId("app:netflix")?.appId, "1")
        XCTAssertEqual(VizioAppCatalog.mapAppId("app:netflix")?.nameSpace, 3)

        XCTAssertEqual(VizioAppCatalog.mapAppId("app:youtube")?.appId, "1")
        XCTAssertEqual(VizioAppCatalog.mapAppId("app:youtube")?.nameSpace, 5)

        XCTAssertEqual(VizioAppCatalog.mapAppId("app:prime_video")?.appId, "4")
        XCTAssertEqual(VizioAppCatalog.mapAppId("app:prime_video")?.nameSpace, 2)

        XCTAssertEqual(VizioAppCatalog.mapAppId("app:hulu")?.appId, "3")
        XCTAssertEqual(VizioAppCatalog.mapAppId("app:hulu")?.nameSpace, 2)

        XCTAssertEqual(VizioAppCatalog.mapAppId("app:disney_plus")?.appId, "75")
        XCTAssertEqual(VizioAppCatalog.mapAppId("app:disney_plus")?.nameSpace, 2)

        XCTAssertEqual(VizioAppCatalog.mapAppId("app:apple_tv")?.appId, "4")
        XCTAssertEqual(VizioAppCatalog.mapAppId("app:apple_tv")?.nameSpace, 3)

        XCTAssertEqual(VizioAppCatalog.mapAppId("app:hbo_max")?.appId, "128")
        XCTAssertEqual(VizioAppCatalog.mapAppId("app:hbo_max")?.nameSpace, 2)

        XCTAssertNil(VizioAppCatalog.mapAppId("app:unknown"))
    }

    func testVizioLaunchBody() {
        let bodyData = VizioAppCatalog.launchAppBody(appId: "1", nameSpace: 3)
        XCTAssertNotNil(bodyData)
        if let data = bodyData,
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let value = json["VALUE"] as? [String: Any] {
            XCTAssertEqual(value["APP_ID"] as? String, "1")
            XCTAssertEqual(value["NAME_SPACE"] as? Int, 3)
            XCTAssertTrue(value["MESSAGE"] is NSNull)
        } else {
            XCTFail("Failed to serialize or parse Vizio launch body")
        }

        XCTAssertNil(VizioAppCatalog.launchAppBody(forAppId: "app:unknown"))
    }
}
