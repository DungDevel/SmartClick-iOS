import Foundation

public struct AndroidTvRemoteMessage: Equatable, Sendable {
    public struct SetActive: Equatable, Sendable {
        public var active: Int32
        public init(active: Int32) { self.active = active }
        public func serialized() -> Data {
            var data = Data()
            data.append(AndroidTvProtobuf.encodeVarint(1 << 3 | 0))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(active)))
            return data
        }
        public static func parse(from data: Data) -> SetActive? {
            var active: Int32 = 0
            var offset = 0
            while offset < data.count {
                guard let tag = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tag >> 3)
                let wt = Int(tag & 0x07)
                if fn == 1, wt == 0, let v = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    active = Int32(v)
                } else {
                    if wt == 0 { _ = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) { offset += Int(len) }
                    else { return nil }
                }
            }
            return SetActive(active: active)
        }
    }

    public struct PingRequest: Equatable, Sendable {
        public init() {}
        public func serialized() -> Data { return Data() }
        public static func parse(from data: Data) -> PingRequest? { return PingRequest() }
    }

    public struct PingResponse: Equatable, Sendable {
        public init() {}
        public func serialized() -> Data { return Data() }
        public static func parse(from data: Data) -> PingResponse? { return PingResponse() }
    }

    public struct KeyInject: Equatable, Sendable {
        public var direction: Int32
        public var keyCode: Int32
        public init(direction: Int32, keyCode: Int32) {
            self.direction = direction
            self.keyCode = keyCode
        }
        public func serialized() -> Data {
            var data = Data()
            data.append(AndroidTvProtobuf.encodeVarint(1 << 3 | 0))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(direction)))
            data.append(AndroidTvProtobuf.encodeVarint(2 << 3 | 0))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(keyCode)))
            return data
        }
        public static func parse(from data: Data) -> KeyInject? {
            var dir: Int32 = 0
            var kc: Int32 = 0
            var offset = 0
            while offset < data.count {
                guard let tag = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tag >> 3)
                let wt = Int(tag & 0x07)
                if fn == 1, wt == 0, let v = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    dir = Int32(v)
                } else if fn == 2, wt == 0, let v = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    kc = Int32(v)
                } else {
                    if wt == 0 { _ = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) { offset += Int(len) }
                    else { return nil }
                }
            }
            return KeyInject(direction: dir, keyCode: kc)
        }
    }

    public struct Start: Equatable, Sendable {
        public init() {}
        public func serialized() -> Data { return Data() }
        public static func parse(from data: Data) -> Start? { return Start() }
    }

    public struct Configure: Equatable, Sendable {
        public var code: Int32
        public init(code: Int32 = 0) { self.code = code }
        public func serialized() -> Data {
            var data = Data()
            if code != 0 {
                data.append(AndroidTvProtobuf.encodeVarint(1 << 3 | 0))
                data.append(AndroidTvProtobuf.encodeVarint(UInt64(code)))
            }
            return data
        }
        public static func parse(from data: Data) -> Configure? {
            var code: Int32 = 0
            var offset = 0
            while offset < data.count {
                guard let tag = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tag >> 3)
                let wt = Int(tag & 0x07)
                if fn == 1, wt == 0, let v = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    code = Int32(v)
                } else {
                    if wt == 0 { _ = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) { offset += Int(len) }
                    else { return nil }
                }
            }
            return Configure(code: code)
        }
    }

    public var setActive: SetActive?
    public var pingRequest: PingRequest?
    public var pingResponse: PingResponse?
    public var keyInject: KeyInject?
    public var start: Start?
    public var configure: Configure?

    public init(
        setActive: SetActive? = nil,
        pingRequest: PingRequest? = nil,
        pingResponse: PingResponse? = nil,
        keyInject: KeyInject? = nil,
        start: Start? = nil,
        configure: Configure? = nil
    ) {
        self.setActive = setActive
        self.pingRequest = pingRequest
        self.pingResponse = pingResponse
        self.keyInject = keyInject
        self.start = start
        self.configure = configure
    }

    public func serialized() -> Data {
        var data = Data()
        if let sa = setActive {
            let saData = sa.serialized()
            data.append(AndroidTvProtobuf.encodeVarint(1 << 3 | 2))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(saData.count)))
            data.append(saData)
        }
        if let pr = pingRequest {
            let prData = pr.serialized()
            data.append(AndroidTvProtobuf.encodeVarint(2 << 3 | 2))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(prData.count)))
            data.append(prData)
        }
        if let pres = pingResponse {
            let presData = pres.serialized()
            data.append(AndroidTvProtobuf.encodeVarint(3 << 3 | 2))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(presData.count)))
            data.append(presData)
        }
        if let ki = keyInject {
            let kiData = ki.serialized()
            data.append(AndroidTvProtobuf.encodeVarint(4 << 3 | 2))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(kiData.count)))
            data.append(kiData)
        }
        if let st = start {
            let stData = st.serialized()
            data.append(AndroidTvProtobuf.encodeVarint(6 << 3 | 2))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(stData.count)))
            data.append(stData)
        }
        if let cfg = configure {
            let cfgData = cfg.serialized()
            data.append(AndroidTvProtobuf.encodeVarint(7 << 3 | 2))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(cfgData.count)))
            data.append(cfgData)
        }
        return data
    }

    public static func parse(from data: Data) -> AndroidTvRemoteMessage? {
        var msg = AndroidTvRemoteMessage()
        var offset = 0
        while offset < data.count {
            guard let tag = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { break }
            let fn = Int(tag >> 3)
            let wt = Int(tag & 0x07)

            switch fn {
            case 1:
                guard wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                let end = offset + Int(len)
                guard end <= data.count else { return nil }
                msg.setActive = SetActive.parse(from: Data(data[offset..<end]))
                offset = end
            case 2:
                guard wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                let end = offset + Int(len)
                guard end <= data.count else { return nil }
                msg.pingRequest = PingRequest.parse(from: Data(data[offset..<end]))
                offset = end
            case 3:
                guard wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                let end = offset + Int(len)
                guard end <= data.count else { return nil }
                msg.pingResponse = PingResponse.parse(from: Data(data[offset..<end]))
                offset = end
            case 4:
                guard wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                let end = offset + Int(len)
                guard end <= data.count else { return nil }
                msg.keyInject = KeyInject.parse(from: Data(data[offset..<end]))
                offset = end
            case 6:
                guard wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                let end = offset + Int(len)
                guard end <= data.count else { return nil }
                msg.start = Start.parse(from: Data(data[offset..<end]))
                offset = end
            case 7:
                guard wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                let end = offset + Int(len)
                guard end <= data.count else { return nil }
                msg.configure = Configure.parse(from: Data(data[offset..<end]))
                offset = end
            default:
                if wt == 0 {
                    _ = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset)
                } else if wt == 2 {
                    guard let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                    offset += Int(len)
                } else {
                    return nil
                }
            }
        }
        return msg
    }

    public static func handleIncomingMessage(_ message: AndroidTvRemoteMessage) -> AndroidTvRemoteMessage? {
        if message.pingRequest != nil {
            return AndroidTvRemoteMessage(pingResponse: PingResponse())
        }
        if message.configure != nil {
            return AndroidTvRemoteMessage(configure: Configure(code: 0))
        }
        if message.setActive != nil {
            return AndroidTvRemoteMessage(setActive: SetActive(active: 1))
        }
        return nil
    }
}
