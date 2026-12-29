import XCTest
@testable import SmartClickCore

final class TvDeviceStoreTests: XCTestCase {
    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: "saved_tv_devices_list")
        UserDefaults.standard.removeObject(forKey: "is_premium_user")
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: "saved_tv_devices_list")
        UserDefaults.standard.removeObject(forKey: "is_premium_user")
        super.tearDown()
    }

    func testFreeTierLimit() {
        let store = TvDeviceStore(isPremium: false)
        let dev1 = SavedTvDevice(name: "Living Room TV", ipAddress: "192.168.1.10", protocolType: "samsung")
        let dev2 = SavedTvDevice(name: "Bedroom TV", ipAddress: "192.168.1.11", protocolType: "lg")

        XCTAssertNoThrow(try store.addDevice(dev1))
        XCTAssertEqual(store.devices.count, 1)
        XCTAssertTrue(store.devices[0].isActive)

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
        let dev1 = SavedTvDevice(name: "Living Room TV", ipAddress: "192.168.1.10", protocolType: "samsung")
        try? store.addDevice(dev1)

        XCTAssertNoThrow(try store.renameDevice(id: dev1.id, newName: "Main Samsung TV"))
        XCTAssertEqual(store.devices[0].name, "Main Samsung TV")

        XCTAssertNoThrow(try store.removeDevice(id: dev1.id))
        XCTAssertTrue(store.devices.isEmpty)
    }

    func testRenameDeviceDurability() {
        let store = TvDeviceStore(isPremium: true)
        let dev1 = SavedTvDevice(name: "Old Name", ipAddress: "192.168.1.20", protocolType: "samsung")
        try? store.addDevice(dev1)

        try? store.renameDevice(id: dev1.id, newName: "New Durable Name")

        // Create new store instance to verify persistence in UserDefaults
        let storeReloaded = TvDeviceStore(isPremium: true)
        XCTAssertEqual(storeReloaded.devices.first(where: { $0.id == dev1.id })?.name, "New Durable Name")
    }
}
