import XCTest
@testable import SmartClickCore

final class LocalMediaServerTests: XCTestCase {
    func testServerStartAndStop() {
        let server = LocalMediaServer.shared
        server.stopServer()
        let url = server.startServer(filePath: "/dummy/path.mp4", port: 8080)
        XCTAssertNotNil(url)
        XCTAssertTrue(url!.contains("/cast/"))
        XCTAssertTrue(url!.contains("8080"))
        XCTAssertTrue(server.isRunning)

        let activeUrl = server.getActiveMediaUrl()
        XCTAssertEqual(activeUrl, url)

        server.stopServer()
        XCTAssertFalse(server.isRunning)
        XCTAssertNil(server.getActiveMediaUrl())
    }
}
