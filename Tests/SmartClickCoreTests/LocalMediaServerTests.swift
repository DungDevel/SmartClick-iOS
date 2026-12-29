import XCTest
@testable import SmartClickCore

final class LocalMediaServerTests: XCTestCase {
    func testServerStartAndStop() {
        let server = LocalMediaServer.shared
        let url = server.startServer(filePath: "/dummy/path.mp4")
        XCTAssertNotNil(url)
        XCTAssertTrue(url!.contains("/cast/"))
        XCTAssertTrue(server.isRunning)

        server.stopServer()
        XCTAssertFalse(server.isRunning)
        XCTAssertNil(server.getActiveMediaUrl())
    }
}
