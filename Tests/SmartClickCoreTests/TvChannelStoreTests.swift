import XCTest
@testable import SmartClickCore

final class TvChannelStoreTests: XCTestCase {
    func testChannelNormalizationAndStorage() {
        let store = TvChannelStore()
        store.channels = []

        store.addChannel(name: "VTV 2", number: 2)
        XCTAssertEqual(store.channels.count, 1)
        XCTAssertEqual(store.findChannel(byName: "vtv2"), 2)
        XCTAssertEqual(store.findChannel(byName: "VTV 2"), 2)
        XCTAssertEqual(store.findChannel(byName: "2"), 2)
        XCTAssertNil(store.findChannel(byName: "VTV20"))
        XCTAssertEqual(store.findChannel(byName: "VTV2 cho tôi"), 2)

        // Invalid input should not be added
        store.addChannel(name: "", number: 5)
        store.addChannel(name: "HTV7", number: 0)
        XCTAssertEqual(store.channels.count, 1)

        store.removeChannel(id: store.channels[0].id)
        XCTAssertTrue(store.channels.isEmpty)
    }
}
