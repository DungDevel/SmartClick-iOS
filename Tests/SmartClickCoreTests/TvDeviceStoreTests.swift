import XCTest
@testable import SmartClickCore

final class TvDeviceStoreTests: XCTestCase {
    func testFreeTierLimit() {
        let store = TvDeviceStore(isPremium: false)
        let dev1 = SavedTvDevice(name: "Living Room TV", ipAddress: "192.168.1.10", protocolType: "samsung")
        let dev2 = SavedTvDevice(name: "Bedroom TV", ipAddress: "192.168.1.11", protocolType: "lg")

        XCTAssertNoThrow(try store.addDevice(dev1))
        XCTAssertEqual(store.devices.count, 1)
        XCTAssertTrue(store.devices[0].isActive)

        // Adding 2nd device should throw freeTierLimitReached on free tier
        XCTAssertThrowsError(try store.addDevice(dev2)) { error in
            XCTAssertEqual(error as? TvDeviceStore.StoreError, .freeTierLimitReached)
        }
    }

    func testPremiumTierAllowsMultipleDevices() {
        let store = TvDeviceStore(isPremium: true)
        let dev1 = SavedTvDevice(name: "Living Room TV", ipAddress: "192.168.1.10", protocolType: "samsung")
        let dev2 = SavedTvDevice(name: "Bedroom TV", ipAddress: "192.168.1.11", protocolType: "lg")

        XCTAssertNoThrow(try store.addDevice(dev1))
        XCTAssertNoThrow(try store.addDevice(dev2))
        XCTAssertEqual(store.devices.count, 2)
    }

    func testRemoveAndRenameDevice() {
        let store = TvDeviceStore(isPremium: true)
        let dev1 = SavedTvDevice(name: "TV 1", ipAddress: "192.168.1.10", protocolType: "samsung")
        try? store.addDevice(dev1)

        XCTAssertNoThrow(try store.renameDevice(id: dev1.id, newName: "Main Samsung TV"))
        XCTAssertEqual(store.devices[0].name, "Main Samsung TV")

        XCTAssertNoThrow(try store.removeDevice(id: dev1.id))
        XCTAssertTrue(store.devices.isEmpty)
    }
}
