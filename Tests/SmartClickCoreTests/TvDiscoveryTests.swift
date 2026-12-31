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
        XCTAssertTrue(ip == nil || !ip!.isEmpty)
    }

    func testParseSonySystemResponse() {
        // Valid TV JSON
        let validJson = "{\"result\":[[{\"productCategory\":\"tv\",\"modelName\":\"KD-55X8500G\"}]],\"id\":33}"
        let info = TvDiscoveryEngine.parseSonySystemResponse(validJson.data(using: .utf8)!)
        XCTAssertTrue(info.isTv)
        XCTAssertEqual(info.modelName, "KD-55X8500G")

        // Non-TV (Audio) JSON
        let audioJson = "{\"result\":[[{\"productCategory\":\"audio\",\"modelName\":\"HT-Z9F\"}]],\"id\":33}"
        let audioInfo = TvDiscoveryEngine.parseSonySystemResponse(audioJson.data(using: .utf8)!)
        XCTAssertFalse(audioInfo.isTv)

        // Error JSON
        let errorJson = "{\"error\":[403,\"Forbidden\"],\"id\":33}"
        let errorInfo = TvDiscoveryEngine.parseSonySystemResponse(errorJson.data(using: .utf8)!)
        XCTAssertFalse(errorInfo.isTv)

        // Garbage data
        let garbage = "not a json"
        let garbageInfo = TvDiscoveryEngine.parseSonySystemResponse(garbage.data(using: .utf8)!)
        XCTAssertFalse(garbageInfo.isTv)
    }

    func testSelectBestTvPriority() {
        let tvLg = DiscoveredTv(name: "LG TV", brand: "LG", protocolType: "lg", ip: "192.168.1.10")
        let tvSamsung = DiscoveredTv(name: "Samsung TV", brand: "Samsung", protocolType: "samsung", ip: "192.168.1.10")
        let tvSony = DiscoveredTv(name: "Sony TV", brand: "Sony", protocolType: "sony", ip: "192.168.1.10")
        let tvRoku = DiscoveredTv(name: "Roku TV", brand: "Roku", protocolType: "roku", ip: "192.168.1.10")
        let tvVizio = DiscoveredTv(name: "Vizio TV", brand: "Vizio", protocolType: "vizio", ip: "192.168.1.10")
        let tvAndroid = DiscoveredTv(name: "Android TV", brand: "Android TV", protocolType: "androidtv", ip: "192.168.1.10")

        // Priority: Samsung, Roku, Sony, Vizio, Android TV, LG
        let best = TvDiscoveryEngine.selectBestTv(from: [tvLg, tvSony, tvSamsung])
        XCTAssertEqual(best?.protocolType, "samsung")

        let best2 = TvDiscoveryEngine.selectBestTv(from: [tvLg, tvVizio, tvRoku])
        XCTAssertEqual(best2?.protocolType, "roku")

        let best3 = TvDiscoveryEngine.selectBestTv(from: [tvLg, tvAndroid, tvVizio])
        XCTAssertEqual(best3?.protocolType, "vizio")
    }
}
