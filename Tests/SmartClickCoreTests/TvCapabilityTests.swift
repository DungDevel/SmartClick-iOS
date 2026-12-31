import XCTest
@testable import SmartClickCore

final class TvCapabilityTests: XCTestCase {
    func testCapabilities() {
        XCTAssertTrue(TvCapabilityChecker.supports(protocolType: "philips", intent: .openChannel("VTV1")))
        XCTAssertFalse(TvCapabilityChecker.supports(protocolType: "philips", intent: .openApp("netflix")))
        XCTAssertFalse(TvCapabilityChecker.supports(protocolType: "philips", intent: .search("test")))
        XCTAssertTrue(TvCapabilityChecker.supports(protocolType: "samsung", intent: .volumeUp))
        XCTAssertTrue(TvCapabilityChecker.supports(protocolType: "samsung", intent: .openApp("youtube")))
        XCTAssertTrue(TvCapabilityChecker.supports(protocolType: "samsung", intent: .search("test")))
        XCTAssertTrue(TvCapabilityChecker.supports(protocolType: "lg", intent: .openApp("youtube")))
        XCTAssertTrue(TvCapabilityChecker.supports(protocolType: "lg", intent: .openChannel("VTV2")))
        XCTAssertTrue(TvCapabilityChecker.supports(protocolType: "roku", intent: .search("test")))
        XCTAssertTrue(TvCapabilityChecker.supports(protocolType: "panasonic", intent: .volumeUp))
        XCTAssertTrue(TvCapabilityChecker.supports(protocolType: "panasonic", intent: .openApp("netflix")))
        XCTAssertTrue(TvCapabilityChecker.supports(protocolType: "panasonic", intent: .openChannel("VTV1")))
    }
}
