import XCTest
@testable import SmartClickCore

final class TvDiscoveryTests: XCTestCase {
    func testGenerateSubnetIps() {
        let ips = TvDiscoveryEngine.generateSubnetIps(from: "192.168.1.50")
        XCTAssertEqual(ips.count, 254)
        XCTAssertEqual(ips.first, "192.168.1.1")
        XCTAssertEqual(ips.last, "192.168.1.254")
    }

    func testGetEn0IpAddress() {
        let ip = TvDiscoveryEngine.getEn0IpAddress()
        // May be nil if no network interface active in test environment, but function should run without crashing
        XCTAssertTrue(ip == nil || !ip!.isEmpty)
    }
}
