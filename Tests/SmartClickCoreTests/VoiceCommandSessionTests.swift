import XCTest
@testable import SmartClickCore

final class VoiceCommandSessionTests: XCTestCase {
    func testSendOnlyOnce() {
        let session = VoiceCommandSession(language: "en")
        var sendCount = 0
        session.onSendCommand = { _ in
            sendCount += 1
        }

        session.startSession()
        session.didReceiveFinalResult("volume up")
        session.didReceiveFinalResult("volume up again")

        XCTAssertEqual(sendCount, 1)
    }

    func testCloseSessionDoesNotSend() {
        let session = VoiceCommandSession(language: "en")
        var sendCount = 0
        session.onSendCommand = { _ in
            sendCount += 1
        }

        session.startSession()
        session.didReceivePartialResult("volume")
        session.closeSession()

        session.userTappedDone()
        XCTAssertEqual(sendCount, 0)
    }

    func testSilenceTimeoutSendsOnce() {
        let expectation = XCTestExpectation(description: "Silence timeout triggers command send once")
        let session = VoiceCommandSession(language: "en")
        var sendCount = 0
        session.onSendCommand = { intent in
            sendCount += 1
            XCTAssertEqual(intent, .volumeUp)
            expectation.fulfill()
        }

        session.startSession()
        session.didReceivePartialResult("volume up")

        wait(for: [expectation], timeout: 3.0)
        XCTAssertEqual(sendCount, 1)
    }
}
