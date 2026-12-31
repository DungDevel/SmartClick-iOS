#if canImport(Security)
import Foundation
import Security
import Network
import SmartClickCore

public final class AndroidTvCertificateManager: Sendable {
    public static let shared = AndroidTvCertificateManager()
    private init() {}

    public func getOrGenerateClientIdentity() -> sec_identity_t? {
        let tag = "com.smartclick.androidtv.clientkey".data(using: .utf8)!

        let identityQuery: [String: Any] = [
            kSecClass as String: kSecClassIdentity,
            kSecAttrApplicationTag as String: tag,
            kSecReturnRef as String: true
        ]
        var identityItem: CFTypeRef?
        if SecItemCopyMatching(identityQuery as CFDictionary, &identityItem) == errSecSuccess, let unwrapped = identityItem, CFGetTypeID(unwrapped) == SecIdentityGetTypeID() {
            let identity = unwrapped as! SecIdentity
            return sec_identity_create(identity)
        }

        let attributes: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
            kSecAttrKeySizeInBits as String: 2048,
            kSecPrivateKeyAttrs as String: [
                kSecAttrIsPermanent as String: true,
                kSecAttrApplicationTag as String: tag
            ]
        ]

        var error: Unmanaged<CFError>?
        guard let privateKey = SecKeyCreateRandomKey(attributes as CFDictionary, &error),
              let publicKey = SecKeyCopyPublicKey(privateKey) else {
            return nil
        }

        guard let pubKeyData = SecKeyCopyExternalRepresentation(publicKey, &error) as Data? else {
            return nil
        }

        guard let certData = generateSelfSignedCertificateDER(privateKey: privateKey, publicKeyDER: pubKeyData),
              let certificate = SecCertificateCreateWithData(nil, certData as CFData) else {
            return nil
        }

        let certDict: [String: Any] = [
            kSecClass as String: kSecClassCertificate,
            kSecValueRef as String: certificate,
            kSecAttrLabel as String: "SmartClickAndroidTvCert",
            kSecAttrIsPermanent as String: true
        ]
        SecItemAdd(certDict as CFDictionary, nil)

        if SecItemCopyMatching(identityQuery as CFDictionary, &identityItem) == errSecSuccess, let unwrapped = identityItem, CFGetTypeID(unwrapped) == SecIdentityGetTypeID() {
            let identity = unwrapped as! SecIdentity
            return sec_identity_create(identity)
        }

        return nil
    }

    private func generateSelfSignedCertificateDER(privateKey: SecKey, publicKeyDER: Data) -> Data? {
        let serialNumber: [UInt8] = [0x02, 0x01, 0x01]
        let sigAlg: [UInt8] = [0x30, 0x0d, 0x06, 0x09, 0x2a, 0x86, 0x48, 0x86, 0xf7, 0x0d, 0x01, 0x01, 0x0b, 0x05, 0x00]

        let cnString = "SmartClick_AndroidTvRemote"
        let cnBytes = Array(cnString.utf8)
        var nameContent: [UInt8] = [0x0c]
        nameContent.append(contentsOf: encodeLength(cnBytes.count))
        nameContent.append(contentsOf: cnBytes)

        var attrTypeAndValue: [UInt8] = [0x06, 0x03, 0x55, 0x04, 0x03]
        attrTypeAndValue.append(contentsOf: nameContent)

        var attributeSeq: [UInt8] = [0x30]
        attributeSeq.append(contentsOf: encodeLength(attrTypeAndValue.count))
        attributeSeq.append(contentsOf: attrTypeAndValue)

        var setSeq: [UInt8] = [0x31]
        setSeq.append(contentsOf: encodeLength(attributeSeq.count))
        setSeq.append(contentsOf: attributeSeq)

        var nameSeq: [UInt8] = [0x30]
        nameSeq.append(contentsOf: encodeLength(setSeq.count))
        nameSeq.append(contentsOf: setSeq)

        let issuer = nameSeq
        let subject = nameSeq

        let notBefore = Array("150101000000Z".utf8)
        let notAfter = Array("491231235959Z".utf8)
        var validityContent: [UInt8] = [0x17, UInt8(notBefore.count)]
        validityContent.append(contentsOf: notBefore)
        validityContent.append(0x17)
        validityContent.append(UInt8(notAfter.count))
        validityContent.append(contentsOf: notAfter)

        var validitySeq: [UInt8] = [0x30]
        validitySeq.append(contentsOf: encodeLength(validityContent.count))
        validitySeq.append(contentsOf: validityContent)

        let spki = Array(AndroidTvPairingCrypto.wrapSubjectPublicKeyInfo(pkcs1DER: publicKeyDER))

        var tbsContent: [UInt8] = []
        tbsContent.append(contentsOf: [0xa0, 0x03, 0x02, 0x01, 0x02])
        tbsContent.append(contentsOf: serialNumber)
        tbsContent.append(contentsOf: sigAlg)
        tbsContent.append(contentsOf: issuer)
        tbsContent.append(contentsOf: validitySeq)
        tbsContent.append(contentsOf: subject)
        tbsContent.append(contentsOf: spki)

        var tbsSeq: [UInt8] = [0x30]
        tbsSeq.append(contentsOf: encodeLength(tbsContent.count))
        tbsSeq.append(contentsOf: tbsContent)

        var error: Unmanaged<CFError>?
        guard let signature = SecKeyCreateSignature(privateKey, .rsaSignatureMessagePKCS1v15SHA256, Data(tbsSeq) as CFData, &error) as Data? else {
            return nil
        }

        var sigBitString: [UInt8] = [0x03]
        let sigBytesWithUnusedBit = [0x00] + Array(signature)
        sigBitString.append(contentsOf: encodeLength(sigBytesWithUnusedBit.count))
        sigBitString.append(contentsOf: sigBytesWithUnusedBit)

        var certContent = tbsSeq
        certContent.append(contentsOf: sigAlg)
        certContent.append(contentsOf: sigBitString)

        var certSeq: [UInt8] = [0x30]
        certSeq.append(contentsOf: encodeLength(certContent.count))
        certSeq.append(contentsOf: certContent)

        return Data(certSeq)
    }

    private func encodeLength(_ length: Int) -> [UInt8] {
        if length < 128 {
            return [UInt8(length)]
        } else if length < 256 {
            return [0x81, UInt8(length)]
        } else {
            return [0x82, UInt8(length >> 8), UInt8(length & 0xFF)]
        }
    }
}
#endif
