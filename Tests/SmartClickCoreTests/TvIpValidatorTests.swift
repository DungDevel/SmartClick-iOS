import XCTest
@testable import SmartClickCore

final class TvIpValidatorTests: XCTestCase {
    func testValidLocalIps() {
        XCTAssertTrue(TvIpValidator.isValidLocalIp("10.0.0.1"))
        XCTAssertTrue(TvIpValidator.isValidLocalIp("10.255.255.255"))
        XCTAssertTrue(TvIpValidator.isValidLocalIp("192.168.1.1"))
        XCTAssertTrue(TvIpValidator.isValidLocalIp("192.168.0.100"))
        XCTAssertTrue(TvIpValidator.isValidLocalIp("172.16.0.1"))
        XCTAssertTrue(TvIpValidator.isValidLocalIp("172.31.255.255"))
        XCTAssertTrue(TvIpValidator.isValidLocalIp("127.0.0.1"))
        XCTAssertTrue(TvIpValidator.isValidLocalIp("localhost"))
    }

    func testInvalidLocalIps() {
        XCTAssertFalse(TvIpValidator.isValidLocalIp("8.8.8.8"))
        XCTAssertFalse(TvIpValidator.isValidLocalIp("172.15.0.1"))
        XCTAssertFalse(TvIpValidator.isValidLocalIp("172.32.0.1"))
        XCTAssertFalse(TvIpValidator.isValidLocalIp("10.256.0.1"))
        XCTAssertFalse(TvIpValidator.isValidLocalIp("192.169.1.1"))
        XCTAssertFalse(TvIpValidator.isValidLocalIp("abc.def.ghi.jkl"))
        XCTAssertFalse(TvIpValidator.isValidLocalIp("192.168.1"))
    }
}
