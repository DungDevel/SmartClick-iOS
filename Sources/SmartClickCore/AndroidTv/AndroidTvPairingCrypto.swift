import Foundation
#if canImport(CryptoKit)
import CryptoKit
#endif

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

    public static func generateSecret(clientModulus: Data, clientExponent: Data, serverModulus: Data, serverExponent: Data, pin: String) -> Data {
        #if canImport(CryptoKit)
        var hasher = SHA256()

        let cm = unsignedBytes(clientModulus)
        hasher.update(data: cm)

        let ce = toPythonExponentBytes(clientExponent)
        hasher.update(data: ce)

        let sm = unsignedBytes(serverModulus)
        hasher.update(data: sm)

        let se = toPythonExponentBytes(serverExponent)
        hasher.update(data: se)

        let tailHex = String(pin.dropFirst(2))
        let tailBytes = hexToBytes(tailHex)
        hasher.update(data: tailBytes)

        let digest = hasher.finalize()
        return Data(digest)
        #else
        return Data(count: 32)
        #endif
    }

    public static func verifyPin(_ pin: String, secretHash: Data) -> Bool {
        guard pin.count >= 2, let firstByte = UInt8(pin.prefix(2), radix: 16) else { return false }
        guard let firstHashByte = secretHash.first else { return false }
        return firstByte == firstHashByte
    }
}
