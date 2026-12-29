import XCTest
@testable import SmartClickCore

final class VoiceCommandSessionTests: XCTestCase {
    func testSendOnlyOnce() {
        let session = VoiceCommandSession()
        var sendCount = 0
        session.onSendCommand = { _ in
            sendCount += 1
        }

        session.startSession()
        session.didReceiveFinalResult("tăng âm lượng")
        session.didReceiveFinalResult("tăng âm lượng lần nữa")

        XCTAssertEqual(sendCount, 1)
    }

    func testCloseSessionDoesNotSend() {
        let session = VoiceCommandSession()
        var sendCount = 0
        session.onSendCommand = { _ in
            sendCount += 1
        }

        session.startSession()
        session.didReceivePartialResult("tăng âm")
        session.closeSession()

        session.userTappedDone()
        XCTAssertEqual(sendCount, 0)
    }
}
