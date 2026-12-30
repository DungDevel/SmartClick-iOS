import XCTest
@testable import SmartClickCore

@MainActor
final class PressHoldRepeaterTests: XCTestCase {
    func testIsRepeatable() {
        XCTAssertTrue(PressHoldRepeater.isRepeatable(.dPadUp))
        XCTAssertTrue(PressHoldRepeater.isRepeatable(.volumeUp))
        XCTAssertTrue(PressHoldRepeater.isRepeatable(.channelUp))
        XCTAssertFalse(PressHoldRepeater.isRepeatable(.ok))
        XCTAssertFalse(PressHoldRepeater.isRepeatable(.home))
        XCTAssertFalse(PressHoldRepeater.isRepeatable(.mute))
    }

    func testRepeaterExecution() async {
        var callCount = 0
        let repeater = PressHoldRepeater(sleepAction: { _ in })

        await repeater.startPress(
            command: .volumeUp,
            isSupportedCheck: { true },
            executeCommand: {
                callCount += 1
            },
            onRepeatStart: {}
        )

        try? await Task.sleep(nanoseconds: 100_000_000)
        repeater.cancel()

        XCTAssertGreaterThan(callCount, 0)
    }
}
