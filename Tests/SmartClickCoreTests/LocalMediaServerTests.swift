import XCTest
@testable import SmartClickCore

final class LocalMediaServerTests: XCTestCase {
    func testServerStartAndStop() {
        let server = LocalMediaServer.shared
        let url = server.startServer(filePath: "/dummy/path.mp4", port: 8089)
        XCTAssertNotNil(url)
        XCTAssertTrue(url!.contains("/cast/"))
        XCTAssertTrue(url!.contains("8089"))
        XCTAssertTrue(server.isRunning)

        let activeUrl = server.getActiveMediaUrl()
        XCTAssertEqual(activeUrl, url)

        server.stopServer()
        XCTAssertFalse(server.isRunning)
        XCTAssertNil(server.getActiveMediaUrl())
    }
}
