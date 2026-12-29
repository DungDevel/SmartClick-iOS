import XCTest
@testable import SmartClickCore

final class PaywallTests: XCTestCase {
    func testPaywallCatalogPlans() {
        let plans = PaywallCatalog.plans
        XCTAssertEqual(plans.count, 3)
        XCTAssertTrue(plans.contains(where: { $0.isDefault && $0.productId == "com.example.smartclick.annual" }))
        XCTAssertTrue(plans.contains(where: { $0.productId == "com.example.smartclick.weekly" }))
        XCTAssertTrue(plans.contains(where: { $0.productId == "com.example.smartclick.lifetime" }))
    }
}
