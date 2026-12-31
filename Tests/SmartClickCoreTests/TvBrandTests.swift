import XCTest
@testable import SmartClickCore

final class TvBrandTests: XCTestCase {
    func testTvBrandProperties() {
        XCTAssertEqual(TvBrand.samsung.rawValue, "samsung")
        XCTAssertEqual(TvBrand.samsung.displayName, "Samsung Tizen")

        XCTAssertEqual(TvBrand.lg.rawValue, "lg")
        XCTAssertEqual(TvBrand.lg.displayName, "LG webOS")

        XCTAssertEqual(TvBrand.roku.rawValue, "roku")
        XCTAssertEqual(TvBrand.roku.displayName, "Roku")

        XCTAssertEqual(TvBrand.sony.rawValue, "sony")
        XCTAssertEqual(TvBrand.sony.displayName, "Sony Bravia")

        XCTAssertEqual(TvBrand.vizio.rawValue, "vizio")
        XCTAssertEqual(TvBrand.vizio.displayName, "Vizio SmartCast")

        XCTAssertEqual(TvBrand.androidtv.rawValue, "androidtv")
        XCTAssertEqual(TvBrand.androidtv.displayName, "Android TV")

        XCTAssertEqual(TvBrand.panasonic.rawValue, "panasonic")
        XCTAssertEqual(TvBrand.panasonic.displayName, "Panasonic Viera")

        XCTAssertEqual(TvBrand.philips.rawValue, "philips")
        XCTAssertEqual(TvBrand.philips.displayName, "Philips JointSpace")

        XCTAssertEqual(TvBrand.allCases.count, 8)
        XCTAssertNil(TvBrand(rawValue: "unknown"))
    }

    func testVolumeUpSupportedByAllBrands() {
        for brand in TvBrand.allCases {
            XCTAssertTrue(brand.supports(.volumeUp), "\(brand.displayName) should support volumeUp")
        }
    }
}
