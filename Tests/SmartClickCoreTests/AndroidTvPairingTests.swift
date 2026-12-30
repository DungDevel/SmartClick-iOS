import XCTest
@testable import SmartClickCore

final class AndroidTvPairingTests: XCTestCase {
    func testVarintEncoding() {
        let v1 = AndroidTvProtobuf.encodeVarint(127)
        XCTAssertEqual(v1, Data([127]))

        let v2 = AndroidTvProtobuf.encodeVarint(128)
        XCTAssertEqual(v2, Data([128, 1]))
    }

    func testSecretGeneration() {
        let clientMod = Data([0x00, 0x12, 0x34, 0x56])
        let clientExp = Data([0x01, 0x00, 0x01])
        let serverMod = Data([0x00, 0x98, 0x76, 0x54])
        let serverExp = Data([0x01, 0x00, 0x01])
        let pin = "1A2B3C"

        let secret = AndroidTvPairingCrypto.generateSecret(
            clientModulus: clientMod,
            clientExponent: clientExp,
            serverModulus: serverMod,
            serverExponent: serverExp,
            pin: pin
        )
        XCTAssertEqual(secret.count, 32)
    }

    func testOuterMessageSerialization() {
        let msg = AndroidTvProtobuf.OuterMessage(
            protocolVersion: 2,
            status: .ok,
            pairingRequest: AndroidTvProtobuf.PairingRequest(serviceName: "atvremote", clientName: "SmartClick")
        )
        let serialized = msg.serialized()
        let parsed = AndroidTvProtobuf.OuterMessage.parse(from: serialized)
        XCTAssertEqual(parsed, msg)
    }
}
