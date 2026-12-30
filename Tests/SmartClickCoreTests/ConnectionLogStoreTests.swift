import XCTest
@testable import SmartClickCore

final class ConnectionLogStoreTests: XCTestCase {
    private let testSuiteName = "ConnectionLogStoreTestsSuite"
    private var testUserDefaults: UserDefaults!

    override func setUp() {
        super.setUp()
        testUserDefaults = UserDefaults(suiteName: testSuiteName)!
        testUserDefaults.removePersistentDomain(forName: testSuiteName)
    }

    override func tearDown() {
        testUserDefaults.removePersistentDomain(forName: testSuiteName)
        testUserDefaults = nil
        super.tearDown()
    }

    func testSaveAndReload() {
        let store1 = ConnectionLogStore(userDefaults: testUserDefaults, maxEntries: 200)
        store1.addLog("Hello test log")

        let store2 = ConnectionLogStore(userDefaults: testUserDefaults, maxEntries: 200)
        let logs = store2.getLogs()
        XCTAssertEqual(logs.count, 1)
        XCTAssertEqual(logs[0].message, "Hello test log")
    }

    func testMaxEntriesLimit200() {
        let store = ConnectionLogStore(userDefaults: testUserDefaults, maxEntries: 5)
        for i in 1...10 {
            store.addLog("Log message \(i)")
        }
        let logs = store.getLogs()
        XCTAssertEqual(logs.count, 5)
        XCTAssertEqual(logs[0].message, "Log message 6")
        XCTAssertEqual(logs[4].message, "Log message 10")
    }

    func testClearLogs() {
        let store = ConnectionLogStore(userDefaults: testUserDefaults, maxEntries: 200)
        store.addLog("Test log")
        XCTAssertFalse(store.getLogs().isEmpty)

        store.clearLogs()
        XCTAssertTrue(store.getLogs().isEmpty)

        let storeReloaded = ConnectionLogStore(userDefaults: testUserDefaults, maxEntries: 200)
        XCTAssertTrue(storeReloaded.getLogs().isEmpty)
    }

    func testTokenFilter() {
        let store = ConnectionLogStore(userDefaults: testUserDefaults, maxEntries: 200)
        store.addLog("Connecting with token and clientKey")

        let logs = store.getLogs()
        XCTAssertEqual(logs.count, 1)
        XCTAssertTrue(logs[0].message.contains("[FILTERED]"))
    }
}
