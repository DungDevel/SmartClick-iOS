import XCTest
@testable import SmartClickCore

final class ChannelCatalogTests: XCTestCase {
    func testLoadChannels() {
        let apps = ChannelCatalog.loadChannels()
        XCTAssertFalse(apps.isEmpty)
        XCTAssertEqual(apps.count, 9)
        XCTAssertEqual(apps[0].name, "YouTube")
        XCTAssertNotNil(apps[0].protocolIds["samsung"])
        XCTAssertNotNil(apps[0].protocolIds["lgwebos"])
    }
}
