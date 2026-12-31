import XCTest
@testable import SmartClickCore

final class AndroidTvPairingTests: XCTestCase {
    func testVarintEncoding() {
        let v1 = AndroidTvProtobuf.encodeVarint(127)
        XCTAssertEqual(v1, Data([127]))

        let v2 = AndroidTvProtobuf.encodeVarint(128)
        XCTAssertEqual(v2, Data([128, 1]))
    }

    func testSecretInputGeneration() {
        let clientMod = Data([0x12, 0x34])
        let clientExp = Data([0x01, 0x00, 0x01])
        let serverMod = Data([0x56, 0x78])
        let serverExp = Data([0x01, 0x00, 0x01])
        let pin = "1A2B3C"

        let input = AndroidTvPairingCrypto.generateSecretInput(
            clientModulus: clientMod,
            clientExponent: clientExp,
            serverModulus: serverMod,
            serverExponent: serverExp,
            pin: pin
        )
        // Expected: unsigned(clientMod) + pythonExp(clientExp) + unsigned(serverMod) + pythonExp(serverExp) + hexToBytes("2B3C")
        XCTAssertFalse(input.isEmpty)
    }

    func testParseRsaPKCS1PublicKey() {
        // Construct valid PKCS#1 RSA public key DER: SEQUENCE { INTEGER modulus, INTEGER exponent }
        // Modulus = 5 (0x05), Exponent = 65537 (0x01, 0x00, 0x01)
        let modulusBytes: [UInt8] = [0x02, 0x01, 0x05] // INTEGER 5
        let exponentBytes: [UInt8] = [0x02, 0x03, 0x01, 0x00, 0x01] // INTEGER 65537
        var content = modulusBytes + exponentBytes
        var der: [UInt8] = [0x30] // SEQUENCE
        der.append(UInt8(content.count))
        der.append(contentsOf: content)

        let parsed = AndroidTvPairingCrypto.parseRsaPKCS1PublicKey(Data(der))
        XCTAssertNotNil(parsed)
        XCTAssertEqual(parsed?.modulus, Data([0x05]))
        XCTAssertEqual(parsed?.exponent, Data([0x01, 0x00, 0x01]))

        // Invalid DER should return nil (no default fallback)
        let invalidDER = Data([0x30, 0x02, 0x02, 0x00])
        XCTAssertNil(AndroidTvPairingCrypto.parseRsaPKCS1PublicKey(invalidDER))
    }

    func testFramingBufferFragmented() {
        let msg = AndroidTvProtobuf.OuterMessage(
            protocolVersion: 2,
            status: .ok,
            pairingRequest: AndroidTvProtobuf.PairingRequest(serviceName: "atvremote", clientName: "SmartClick")
        )
        let serialized = msg.serialized()
        let framed = AndroidTvProtobuf.encodeDelimited(payload: serialized)

        let buffer = AndroidTvProtobuf.AndroidTvFramingBuffer()

        // Feed byte by byte (fragmented / cut-small)
        for i in 0..<framed.count - 1 {
            buffer.append(Data([framed[i]]))
            XCTAssertNil(buffer.nextMessage())
        }

        // Feed last byte
        buffer.append(Data([framed[framed.count - 1]]))
        let decodedPayload = buffer.nextMessage()
        XCTAssertNotNil(decodedPayload)

        let parsed = AndroidTvProtobuf.OuterMessage.parse(from: decodedPayload!)
        XCTAssertEqual(parsed, msg)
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
