import Foundation

public struct AndroidTvProtobuf {
    // MARK: - Varint Encoding / Decoding
    public static func encodeVarint(_ value: UInt64) -> Data {
        var val = value
        var data = Data()
        while val > 0x7F {
            data.append(UInt8((val & 0x7F) | 0x80))
            val >>= 7
        }
        data.append(UInt8(val & 0x7F))
        return data
    }

    public static func decodeVarint(from data: Data, offset: inout Int) -> UInt64? {
        var result: UInt64 = 0
        var shift = 0
        while offset < data.count {
            let byte = data[offset]
            offset += 1
            result |= UInt64(byte & 0x7F) << shift
            if (byte & 0x80) == 0 {
                return result
            }
            shift += 7
            if shift >= 64 { break }
        }
        return nil
    }

    public static func encodeDelimited(payload: Data) -> Data {
        var result = encodeVarint(UInt64(payload.count))
        result.append(payload)
        return result
    }

    // MARK: - Protobuf Models & Encoders/Decoders
    public struct OuterMessage: Equatable, Sendable {
        public enum Status: UInt32, Sendable {
            case ok = 200
            case error = 400
            case badConfiguration = 401
            case badSecret = 402
        }

        public var protocolVersion: UInt32
        public var status: Status
        public var pairingRequest: PairingRequest?
        public var pairingRequestAck: PairingRequestAck?
        public var options: Options?
        public var configuration: Configuration?
        public var configurationAck: Bool
        public var secret: Data?
        public var secretAck: Data?

        public init(
            protocolVersion: UInt32 = 2,
            status: Status = .ok,
            pairingRequest: PairingRequest? = nil,
            pairingRequestAck: PairingRequestAck? = nil,
            options: Options? = nil,
            configuration: Configuration? = nil,
            configurationAck: Bool = false,
            secret: Data? = nil,
            secretAck: Data? = nil
        ) {
            self.protocolVersion = protocolVersion
            self.status = status
            self.pairingRequest = pairingRequest
            self.pairingRequestAck = pairingRequestAck
            self.options = options
            self.configuration = configuration
            self.configurationAck = configurationAck
            self.secret = secret
            self.secretAck = secretAck
        }

        public func serialized() -> Data {
            var data = Data()
            // field 1: protocol_version (varint)
            data.append(encodeTag(fieldNumber: 1, wireType: 0))
            data.append(encodeVarint(UInt64(protocolVersion)))

            // field 2: status (varint)
            data.append(encodeTag(fieldNumber: 2, wireType: 0))
            data.append(encodeVarint(UInt64(status.rawValue)))

            // field 10: pairing_request
            if let pr = pairingRequest {
                let prData = pr.serialized()
                data.append(encodeTag(fieldNumber: 10, wireType: 2))
                data.append(encodeVarint(UInt64(prData.count)))
                data.append(prData)
            }

            // field 11: pairing_request_ack
            if let pra = pairingRequestAck {
                let praData = pra.serialized()
                data.append(encodeTag(fieldNumber: 11, wireType: 2))
                data.append(encodeVarint(UInt64(praData.count)))
                data.append(praData)
            }

            // field 20: options
            if let opt = options {
                let optData = opt.serialized()
                data.append(encodeTag(fieldNumber: 20, wireType: 2))
                data.append(encodeVarint(UInt64(optData.count)))
                data.append(optData)
            }

            // field 30: configuration
            if let cfg = configuration {
                let cfgData = cfg.serialized()
                data.append(encodeTag(fieldNumber: 30, wireType: 2))
                data.append(encodeVarint(UInt64(cfgData.count)))
                data.append(cfgData)
            }

            // field 31: configuration_ack
            if configurationAck {
                let ackData = Data()
                data.append(encodeTag(fieldNumber: 31, wireType: 2))
                data.append(encodeVarint(UInt64(ackData.count)))
                data.append(ackData)
            }

            // field 40: secret
            if let sec = secret {
                let secData = Secret(secret: sec).serialized()
                data.append(encodeTag(fieldNumber: 40, wireType: 2))
                data.append(encodeVarint(UInt64(secData.count)))
                data.append(secData)
            }

            // field 41: secret_ack
            if let sack = secretAck {
                let sackData = SecretAck(secret: sack).serialized()
                data.append(encodeTag(fieldNumber: 41, wireType: 2))
                data.append(encodeVarint(UInt64(sackData.count)))
                data.append(sackData)
            }

            return data
        }

        public static func parse(from data: Data) -> OuterMessage? {
            var msg = OuterMessage()
            var offset = 0
            while offset < data.count {
                guard let tagVarint = decodeVarint(from: data, offset: &offset) else { break }
                let fieldNumber = Int(tagVarint >> 3)
                let wireType = Int(tagVarint & 0x07)

                switch fieldNumber {
                case 1:
                    guard wireType == 0, let v = decodeVarint(from: data, offset: &offset) else { return nil }
                    msg.protocolVersion = UInt32(v)
                case 2:
                    guard wireType == 0, let v = decodeVarint(from: data, offset: &offset) else { return nil }
                    msg.status = Status(rawValue: UInt32(v)) ?? .error
                case 10:
                    guard wireType == 2, let len = decodeVarint(from: data, offset: &offset) else { return nil }
                    let end = offset + Int(len)
                    guard end <= data.count else { return nil }
                    let subData = data[offset..<end]
                    offset = end
                    msg.pairingRequest = PairingRequest.parse(from: Data(subData))
                case 11:
                    guard wireType == 2, let len = decodeVarint(from: data, offset: &offset) else { return nil }
                    let end = offset + Int(len)
                    guard end <= data.count else { return nil }
                    let subData = data[offset..<end]
                    offset = end
                    msg.pairingRequestAck = PairingRequestAck.parse(from: Data(subData))
                case 20:
                    guard wireType == 2, let len = decodeVarint(from: data, offset: &offset) else { return nil }
                    let end = offset + Int(len)
                    guard end <= data.count else { return nil }
                    let subData = data[offset..<end]
                    offset = end
                    msg.options = Options.parse(from: Data(subData))
                case 30:
                    guard wireType == 2, let len = decodeVarint(from: data, offset: &offset) else { return nil }
                    let end = offset + Int(len)
                    guard end <= data.count else { return nil }
                    let subData = data[offset..<end]
                    offset = end
                    msg.configuration = Configuration.parse(from: Data(subData))
                case 31:
                    guard wireType == 2, let len = decodeVarint(from: data, offset: &offset) else { return nil }
                    offset += Int(len)
                    msg.configurationAck = true
                case 40:
                    guard wireType == 2, let len = decodeVarint(from: data, offset: &offset) else { return nil }
                    let end = offset + Int(len)
                    guard end <= data.count else { return nil }
                    let subData = data[offset..<end]
                    offset = end
                    if let sec = Secret.parse(from: Data(subData)) {
                        msg.secret = sec.secret
                    }
                case 41:
                    guard wireType == 2, let len = decodeVarint(from: data, offset: &offset) else { return nil }
                    let end = offset + Int(len)
                    guard end <= data.count else { return nil }
                    let subData = data[offset..<end]
                    offset = end
                    if let sack = SecretAck.parse(from: Data(subData)) {
                        msg.secretAck = sack.secret
                    }
                default:
                    // skip field
                    if wireType == 0 {
                        _ = decodeVarint(from: data, offset: &offset)
                    } else if wireType == 2 {
                        guard let len = decodeVarint(from: data, offset: &offset) else { return nil }
                        offset += Int(len)
                    } else {
                        return nil
                    }
                }
            }
            return msg
        }
    }

    public struct PairingRequest: Equatable, Sendable {
        public var serviceName: String
        public var clientName: String

        public init(serviceName: String, clientName: String) {
            self.serviceName = serviceName
            self.clientName = clientName
        }

        public func serialized() -> Data {
            var data = Data()
            if let snData = serviceName.data(using: .utf8) {
                data.append(encodeTag(fieldNumber: 1, wireType: 2))
                data.append(encodeVarint(UInt64(snData.count)))
                data.append(snData)
            }
            if let cnData = clientName.data(using: .utf8) {
                data.append(encodeTag(fieldNumber: 2, wireType: 2))
                data.append(encodeVarint(UInt64(cnData.count)))
                data.append(cnData)
            }
            return data
        }

        public static func parse(from data: Data) -> PairingRequest? {
            var sn = ""
            var cn = ""
            var offset = 0
            while offset < data.count {
                guard let tagVarint = decodeVarint(from: data, offset: &offset) else { break }
                let fieldNumber = Int(tagVarint >> 3)
                let wireType = Int(tagVarint & 0x07)
                if fieldNumber == 1, wireType == 2, let len = decodeVarint(from: data, offset: &offset) {
                    let end = offset + Int(len)
                    sn = String(data: data[offset..<end], encoding: .utf8) ?? ""
                    offset = end
                } else if fieldNumber == 2, wireType == 2, let len = decodeVarint(from: data, offset: &offset) {
                    let end = offset + Int(len)
                    cn = String(data: data[offset..<end], encoding: .utf8) ?? ""
                    offset = end
                } else {
                    if wireType == 0 { _ = decodeVarint(from: data, offset: &offset) }
                    else if wireType == 2, let len = decodeVarint(from: data, offset: &offset) { offset += Int(len) }
                    else { return nil }
                }
            }
            return PairingRequest(serviceName: sn, clientName: cn)
        }
    }

    public struct PairingRequestAck: Equatable, Sendable {
        public var serverName: String
        public init(serverName: String) { self.serverName = serverName }
        public func serialized() -> Data {
            var data = Data()
            if let snData = serverName.data(using: .utf8) {
                data.append(encodeTag(fieldNumber: 1, wireType: 2))
                data.append(encodeVarint(UInt64(snData.count)))
                data.append(snData)
            }
            return data
        }
        public static func parse(from data: Data) -> PairingRequestAck? {
            var sn = ""
            var offset = 0
            while offset < data.count {
                guard let tagVarint = decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tagVarint >> 3)
                let wt = Int(tagVarint & 0x07)
                if fn == 1, wt == 2, let len = decodeVarint(from: data, offset: &offset) {
                    let end = offset + Int(len)
                    sn = String(data: data[offset..<end], encoding: .utf8) ?? ""
                    offset = end
                } else {
                    if wt == 0 { _ = decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = decodeVarint(from: data, offset: &offset) { offset += Int(len) }
                    else { return nil }
                }
            }
            return PairingRequestAck(serverName: sn)
        }
    }

    public struct EncodingOption: Equatable, Sendable {
        public var type: UInt32
        public var symbolLength: UInt32
        public init(type: UInt32, symbolLength: UInt32) {
            self.type = type
            self.symbolLength = symbolLength
        }
        public func serialized() -> Data {
            var data = Data()
            data.append(encodeTag(fieldNumber: 1, wireType: 0))
            data.append(encodeVarint(UInt64(type)))
            data.append(encodeTag(fieldNumber: 2, wireType: 0))
            data.append(encodeVarint(UInt64(symbolLength)))
            return data
        }
        public static func parse(from data: Data) -> EncodingOption? {
            var t: UInt32 = 0
            var sl: UInt32 = 0
            var offset = 0
            while offset < data.count {
                guard let tagVarint = decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tagVarint >> 3)
                let wt = Int(tagVarint & 0x07)
                if fn == 1, wt == 0, let v = decodeVarint(from: data, offset: &offset) {
                    t = UInt32(v)
                } else if fn == 2, wt == 0, let v = decodeVarint(from: data, offset: &offset) {
                    sl = UInt32(v)
                } else {
                    if wt == 0 { _ = decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = decodeVarint(from: data, offset: &offset) { offset += Int(len) }
                    else { return nil }
                }
            }
            return EncodingOption(type: t, symbolLength: sl)
        }
    }

    public struct Options: Equatable, Sendable {
        public var inputEncodings: [EncodingOption]
        public var outputEncodings: [EncodingOption]
        public var preferredRole: UInt32

        public init(inputEncodings: [EncodingOption] = [], outputEncodings: [EncodingOption] = [], preferredRole: UInt32 = 0) {
            self.inputEncodings = inputEncodings
            self.outputEncodings = outputEncodings
            self.preferredRole = preferredRole
        }

        public func serialized() -> Data {
            var data = Data()
            for ie in inputEncodings {
                let ieData = ie.serialized()
                data.append(encodeTag(fieldNumber: 1, wireType: 2))
                data.append(encodeVarint(UInt64(ieData.count)))
                data.append(ieData)
            }
            for oe in outputEncodings {
                let oeData = oe.serialized()
                data.append(encodeTag(fieldNumber: 2, wireType: 2))
                data.append(encodeVarint(UInt64(oeData.count)))
                data.append(oeData)
            }
            if preferredRole != 0 {
                data.append(encodeTag(fieldNumber: 3, wireType: 0))
                data.append(encodeVarint(UInt64(preferredRole)))
            }
            return data
        }

        public static func parse(from data: Data) -> Options? {
            var ie: [EncodingOption] = []
            var oe: [EncodingOption] = []
            var pr: UInt32 = 0
            var offset = 0
            while offset < data.count {
                guard let tagVarint = decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tagVarint >> 3)
                let wt = Int(tagVarint & 0x07)
                if fn == 1, wt == 2, let len = decodeVarint(from: data, offset: &offset) {
                    let end = offset + Int(len)
                    if let enc = EncodingOption.parse(from: Data(data[offset..<end])) {
                        ie.append(enc)
                    }
                    offset = end
                } else if fn == 2, wt == 2, let len = decodeVarint(from: data, offset: &offset) {
                    let end = offset + Int(len)
                    if let enc = EncodingOption.parse(from: Data(data[offset..<end])) {
                        oe.append(enc)
                    }
                    offset = end
                } else if fn == 3, wt == 0, let v = decodeVarint(from: data, offset: &offset) {
                    pr = UInt32(v)
                } else {
                    if wt == 0 { _ = decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = decodeVarint(from: data, offset: &offset) { offset += Int(len) }
                    else { return nil }
                }
            }
            return Options(inputEncodings: ie, outputEncodings: oe, preferredRole: pr)
        }
    }

    public struct Configuration: Equatable, Sendable {
        public var encoding: EncodingOption?
        public var clientRole: UInt32

        public init(encoding: EncodingOption? = nil, clientRole: UInt32 = 0) {
            self.encoding = encoding
            self.clientRole = clientRole
        }

        public func serialized() -> Data {
            var data = Data()
            if let enc = encoding {
                let encData = enc.serialized()
                data.append(encodeTag(fieldNumber: 1, wireType: 2))
                data.append(encodeVarint(UInt64(encData.count)))
                data.append(encData)
            }
            if clientRole != 0 {
                data.append(encodeTag(fieldNumber: 2, wireType: 0))
                data.append(encodeVarint(UInt64(clientRole)))
            }
            return data
        }

        public static func parse(from data: Data) -> Configuration? {
            var enc: EncodingOption? = nil
            var cr: UInt32 = 0
            var offset = 0
            while offset < data.count {
                guard let tagVarint = decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tagVarint >> 3)
                let wt = Int(tagVarint & 0x07)
                if fn == 1, wt == 2, let len = decodeVarint(from: data, offset: &offset) {
                    let end = offset + Int(len)
                    enc = EncodingOption.parse(from: Data(data[offset..<end]))
                    offset = end
                } else if fn == 2, wt == 0, let v = decodeVarint(from: data, offset: &offset) {
                    cr = UInt32(v)
                } else {
                    if wt == 0 { _ = decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = decodeVarint(from: data, offset: &offset) { offset += Int(len) }
                    else { return nil }
                }
            }
            return Configuration(encoding: enc, clientRole: cr)
        }
    }

    public struct Secret: Equatable, Sendable {
        public var secret: Data
        public init(secret: Data) { self.secret = secret }
        public func serialized() -> Data {
            var data = Data()
            data.append(encodeTag(fieldNumber: 1, wireType: 2))
            data.append(encodeVarint(UInt64(secret.count)))
            data.append(secret)
            return data
        }
        public static func parse(from data: Data) -> Secret? {
            var sec = Data()
            var offset = 0
            while offset < data.count {
                guard let tagVarint = decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tagVarint >> 3)
                let wt = Int(tagVarint & 0x07)
                if fn == 1, wt == 2, let len = decodeVarint(from: data, offset: &offset) {
                    let end = offset + Int(len)
                    sec = Data(data[offset..<end])
                    offset = end
                } else {
                    if wt == 0 { _ = decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = decodeVarint(from: data, offset: &offset) { offset += Int(len) }
                    else { return nil }
                }
            }
            return Secret(secret: sec)
        }
    }

    public struct SecretAck: Equatable, Sendable {
        public var secret: Data
        public init(secret: Data) { self.secret = secret }
        public func serialized() -> Data {
            var data = Data()
            data.append(encodeTag(fieldNumber: 1, wireType: 2))
            data.append(encodeVarint(UInt64(secret.count)))
            data.append(secret)
            return data
        }
        public static func parse(from data: Data) -> SecretAck? {
            var sec = Data()
            var offset = 0
            while offset < data.count {
                guard let tagVarint = decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tagVarint >> 3)
                let wt = Int(tagVarint & 0x07)
                if fn == 1, wt == 2, let len = decodeVarint(from: data, offset: &offset) {
                    let end = offset + Int(len)
                    sec = Data(data[offset..<end])
                    offset = end
                } else {
                    if wt == 0 { _ = decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = decodeVarint(from: data, offset: &offset) { offset += Int(len) }
                    else { return nil }
                }
            }
            return SecretAck(secret: sec)
        }
    }

    private static func encodeTag(fieldNumber: Int, wireType: Int) -> Data {
        let val = UInt64((fieldNumber << 3) | wireType)
        return encodeVarint(val)
    }

    // MARK: - Delimited Read/Write for Stream
    public static func writeDelimited(message: OuterMessage, to stream: OutputStream) {
        let payload = message.serialized()
        let framed = encodeDelimited(payload: payload)
        framed.withUnsafeBytes { ptr in
            if let baseAddress = ptr.baseAddress {
                stream.write(baseAddress.assumingMemoryBound(to: UInt8.self), maxLength: framed.count)
            }
        }
    }

    public static func readDelimited(from stream: InputStream) -> OuterMessage? {
        var lenVarint: UInt64 = 0
        var shift: UInt64 = 0
        var byteBuffer = [UInt8(0)]
        while stream.hasBytesAvailable {
            let readCount = stream.read(&byteBuffer, maxLength: 1)
            if readCount <= 0 { return nil }
            let b = byteBuffer[0]
            lenVarint |= UInt64(b & 0x7F) << shift
            if (b & 0x80) == 0 {
                break
            }
            shift += 7
            if shift >= 64 { return nil }
        }
        if lenVarint == 0 { return nil }

        var payloadBuffer = Data(count: Int(lenVarint))
        var totalRead = 0
        while totalRead < Int(lenVarint) && stream.hasBytesAvailable {
            let count = payloadBuffer.withUnsafeMutableBytes { ptr in
                stream.read(ptr.baseAddress!.advanced(by: totalRead).assumingMemoryBound(to: UInt8.self), maxLength: Int(lenVarint) - totalRead)
            }
            if count <= 0 { break }
            totalRead += count
        }
        if totalRead != Int(lenVarint) { return nil }
        return OuterMessage.parse(from: payloadBuffer)
    }
}
