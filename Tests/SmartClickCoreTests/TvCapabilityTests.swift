import XCTest
@testable import SmartClickCore

final class TvCapabilityTests: XCTestCase {
    func testCapabilities() {
        XCTAssertTrue(TvCapabilityChecker.supports(protocolType: "samsung", intent: .volumeUp))
        XCTAssertFalse(TvCapabilityChecker.supports(protocolType: "samsung", intent: .openApp("youtube")))
        XCTAssertFalse(TvCapabilityChecker.supports(protocolType: "samsung", intent: .search("test")))
        XCTAssertTrue(TvCapabilityChecker.supports(protocolType: "lg", intent: .openApp("youtube")))
        XCTAssertTrue(TvCapabilityChecker.supports(protocolType: "roku", intent: .search("test")))
    }
}
