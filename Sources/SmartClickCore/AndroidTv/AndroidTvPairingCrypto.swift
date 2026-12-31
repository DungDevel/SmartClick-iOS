import Foundation

public struct AndroidTvPairingCrypto {
    public static func toPythonExponentBytes(_ exponent: Data) -> Data {
        var hex = exponent.map { String(format: "%02X", $0) }.joined()
        if hex.count % 2 != 0 {
            hex = "0" + hex
        }
        if hex.count >= 2, let firstByte = UInt8(hex.prefix(2), radix: 16), firstByte >= 0x80 {
            hex = "00" + hex
        }
        return hexToBytes(hex)
    }

    public static func hexToBytes(_ hex: String) -> Data {
        var data = Data()
        var index = hex.startIndex
        while index < hex.endIndex {
            let nextIndex = hex.index(index, offsetBy: 2, limitedBy: hex.endIndex) ?? hex.endIndex
            let byteString = hex[index..<nextIndex]
            if let num = UInt8(byteString, radix: 16) {
                data.append(num)
            }
            index = nextIndex
        }
        return data
    }

    public static func unsignedBytes(_ data: Data) -> Data {
        var d = data
        while d.first == 0 && d.count > 1 {
            d.removeFirst()
        }
        return d
    }

    public static func wrapSubjectPublicKeyInfo(pkcs1DER: Data) -> Data {
        // AlgorithmIdentifier for rsaEncryption: 1.2.840.113549.1.1.1 with NULL parameters
        let algId: [UInt8] = [0x30, 0x0d, 0x06, 0x09, 0x2a, 0x86, 0x48, 0x86, 0xf7, 0x0d, 0x01, 0x01, 0x01, 0x05, 0x00]

        // BIT STRING wrapping pkcs1DER (with 0 unused bits prefix byte 0x00)
        var bitStringContent: [UInt8] = [0x00]
        bitStringContent.append(contentsOf: pkcs1DER)

        var bitStringTagAndLen: [UInt8] = [0x03] // BIT STRING tag
        bitStringTagAndLen.append(contentsOf: encodeDERLength(bitStringContent.count))

        var spkiContent = algId
        spkiContent.append(contentsOf: bitStringTagAndLen)
        spkiContent.append(contentsOf: bitStringContent)

        var spkiSeq: [UInt8] = [0x30] // SEQUENCE tag
        spkiSeq.append(contentsOf: encodeDERLength(spkiContent.count))
        spkiSeq.append(contentsOf: spkiContent)

        return Data(spkiSeq)
    }

    public static func parseRsaPKCS1PublicKey(_ der: Data) -> (modulus: Data, exponent: Data)? {
        // Strict ASN.1 DER parser for PKCS#1 RSA public key: SEQUENCE { modulus INTEGER, exponent INTEGER }
        var offset = 0
        guard offset < der.count, der[offset] == 0x30 else { return nil }
        offset += 1

        guard let seqLen = decodeDERLength(der, offset: &offset) else { return nil }
        guard offset + seqLen <= der.count else { return nil }

        let endSeq = offset + seqLen
        var integers: [Data] = []

        while offset < endSeq {
            guard offset < der.count, der[offset] == 0x02 else { return nil } // INTEGER tag
            offset += 1
            guard let intLen = decodeDERLength(der, offset: &offset) else { return nil }
            guard offset + intLen <= der.count else { return nil }
            let intContent = Data(der[offset..<offset+intLen])
            offset += intLen
            integers.append(intContent)
        }

        guard integers.count >= 2 else { return nil }
        let mod = unsignedBytes(integers[0])
        let exp = unsignedBytes(integers[1])
        return (mod, exp)
    }

    public static func generateSecretInput(clientModulus: Data, clientExponent: Data, serverModulus: Data, serverExponent: Data, pin: String) -> Data {
        var input = Data()
        input.append(unsignedBytes(clientModulus))
        input.append(toPythonExponentBytes(clientExponent))
        input.append(unsignedBytes(serverModulus))
        input.append(toPythonExponentBytes(serverExponent))

        let tailHex = String(pin.dropFirst(2))
        input.append(hexToBytes(tailHex))
        return input
    }

    public static func verifyPin(_ pin: String, secretHash: Data) -> Bool {
        guard pin.count >= 2, let firstByte = UInt8(pin.prefix(2), radix: 16) else { return false }
        guard let firstHashByte = secretHash.first else { return false }
        return firstByte == firstHashByte
    }

    private static func decodeDERLength(_ data: Data, offset: inout Int) -> Int? {
        guard offset < data.count else { return nil }
        let first = data[offset]
        offset += 1
        if (first & 0x80) == 0 {
            return Int(first)
        }
        let count = Int(first & 0x7F)
        var length = 0
        for _ in 0..<count {
            guard offset < data.count else { return nil }
            length = (length << 8) + Int(data[offset])
            offset += 1
        }
        return length
    }

    private static func encodeDERLength(_ length: Int) -> [UInt8] {
        if length < 128 {
            return [UInt8(length)]
        } else if length < 256 {
            return [0x81, UInt8(length)]
        } else {
            return [0x82, UInt8(length >> 8), UInt8(length & 0xFF)]
        }
    }
}
