import Foundation

public struct AndroidTvRemoteMessage: Equatable, Sendable {
    public struct KeyInject: Equatable, Sendable {
        public var keyCode: Int32
        public var direction: Int32
        public init(keyCode: Int32, direction: Int32) {
            self.keyCode = keyCode
            self.direction = direction
        }
        public func serialized() -> Data {
            var data = Data()
            if keyCode != 0 {
                data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 1, wireType: 0))
                data.append(AndroidTvProtobuf.encodeVarint(UInt64(keyCode)))
            }
            if direction != 0 {
                data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 2, wireType: 0))
                data.append(AndroidTvProtobuf.encodeVarint(UInt64(direction)))
            }
            return data
        }
        public static func parse(from data: Data) -> KeyInject? {
            var kc: Int32 = 0
            var dir: Int32 = 0
            var offset = 0
            while offset < data.count {
                guard let tag = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tag >> 3)
                let wt = Int(tag & 0x07)
                if fn == 1, wt == 0, let v = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    kc = Int32(v)
                } else if fn == 2, wt == 0, let v = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    dir = Int32(v)
                } else {
                    if wt == 0 { _ = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                        let lenInt = Int(len)
                        guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                        offset += lenInt
                    } else { return nil }
                }
            }
            return KeyInject(keyCode: kc, direction: dir)
        }
    }

    public struct PingRequest: Equatable, Sendable {
        public var val1: Int64
        public var val2: Int64
        public init(val1: Int64 = 0, val2: Int64 = 0) {
            self.val1 = val1
            self.val2 = val2
        }
        public func serialized() -> Data {
            var data = Data()
            if val1 != 0 {
                data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 1, wireType: 0))
                data.append(AndroidTvProtobuf.encodeVarint(UInt64(val1)))
            }
            if val2 != 0 {
                data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 2, wireType: 0))
                data.append(AndroidTvProtobuf.encodeVarint(UInt64(val2)))
            }
            return data
        }
        public static func parse(from data: Data) -> PingRequest? {
            var v1: Int64 = 0
            var v2: Int64 = 0
            var offset = 0
            while offset < data.count {
                guard let tag = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tag >> 3)
                let wt = Int(tag & 0x07)
                if fn == 1, wt == 0, let v = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    v1 = Int64(v)
                } else if fn == 2, wt == 0, let v = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    v2 = Int64(v)
                } else {
                    if wt == 0 { _ = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                        let lenInt = Int(len)
                        guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                        offset += lenInt
                    } else { return nil }
                }
            }
            return PingRequest(val1: v1, val2: v2)
        }
    }

    public struct PingResponse: Equatable, Sendable {
        public var val1: Int64
        public init(val1: Int64 = 0) {
            self.val1 = val1
        }
        public func serialized() -> Data {
            var data = Data()
            if val1 != 0 {
                data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 1, wireType: 0))
                data.append(AndroidTvProtobuf.encodeVarint(UInt64(val1)))
            }
            return data
        }
        public static func parse(from data: Data) -> PingResponse? {
            var v1: Int64 = 0
            var offset = 0
            while offset < data.count {
                guard let tag = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tag >> 3)
                let wt = Int(tag & 0x07)
                if fn == 1, wt == 0, let v = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    v1 = Int64(v)
                } else {
                    if wt == 0 { _ = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                        let lenInt = Int(len)
                        guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                        offset += lenInt
                    } else { return nil }
                }
            }
            return PingResponse(val1: v1)
        }
    }

    public struct SetActive: Equatable, Sendable {
        public var active: Int32
        public init(active: Int32 = 0) {
            self.active = active
        }
        public func serialized() -> Data {
            var data = Data()
            if active != 0 {
                data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 1, wireType: 0))
                data.append(AndroidTvProtobuf.encodeVarint(UInt64(active)))
            }
            return data
        }
        public static func parse(from data: Data) -> SetActive? {
            var act: Int32 = 0
            var offset = 0
            while offset < data.count {
                guard let tag = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tag >> 3)
                let wt = Int(tag & 0x07)
                if fn == 1, wt == 0, let v = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    act = Int32(v)
                } else {
                    if wt == 0 { _ = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                        let lenInt = Int(len)
                        guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                        offset += lenInt
                    } else { return nil }
                }
            }
            return SetActive(active: act)
        }
    }

    public struct Start: Equatable, Sendable {
        public var started: Bool
        public init(started: Bool = false) {
            self.started = started
        }
        public func serialized() -> Data {
            var data = Data()
            data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 1, wireType: 0))
            data.append(AndroidTvProtobuf.encodeVarint(started ? 1 : 0))
            return data
        }
        public static func parse(from data: Data) -> Start? {
            var st = false
            var offset = 0
            while offset < data.count {
                guard let tag = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tag >> 3)
                let wt = Int(tag & 0x07)
                if fn == 1, wt == 0, let v = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    st = (v != 0)
                } else {
                    if wt == 0 { _ = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                        let lenInt = Int(len)
                        guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                        offset += lenInt
                    } else { return nil }
                }
            }
            return Start(started: st)
        }
    }

    public struct DeviceInfo: Equatable, Sendable {
        public var unknown1: Int32
        public var unknown2: String
        public var packageName: String
        public var appVersion: String

        public init(unknown1: Int32 = 0, unknown2: String = "", packageName: String = "", appVersion: String = "") {
            self.unknown1 = unknown1
            self.unknown2 = unknown2
            self.packageName = packageName
            self.appVersion = appVersion
        }

        public func serialized() -> Data {
            var data = Data()
            if unknown1 != 0 {
                data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 3, wireType: 0))
                data.append(AndroidTvProtobuf.encodeVarint(UInt64(unknown1)))
            }
            if !unknown2.isEmpty, let u2Data = unknown2.data(using: .utf8) {
                data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 4, wireType: 2))
                data.append(AndroidTvProtobuf.encodeVarint(UInt64(u2Data.count)))
                data.append(u2Data)
            }
            if !packageName.isEmpty, let pData = packageName.data(using: .utf8) {
                data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 5, wireType: 2))
                data.append(AndroidTvProtobuf.encodeVarint(UInt64(pData.count)))
                data.append(pData)
            }
            if !appVersion.isEmpty, let aData = appVersion.data(using: .utf8) {
                data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 6, wireType: 2))
                data.append(AndroidTvProtobuf.encodeVarint(UInt64(aData.count)))
                data.append(aData)
            }
            return data
        }

        public static func parse(from data: Data) -> DeviceInfo? {
            var u1: Int32 = 0
            var u2 = ""
            var pkg = ""
            var ver = ""
            var offset = 0
            while offset < data.count {
                guard let tag = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tag >> 3)
                let wt = Int(tag & 0x07)
                if fn == 3, wt == 0, let v = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    u1 = Int32(v)
                } else if fn == 4, wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    let lenInt = Int(len)
                    guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                    let end = offset + lenInt
                    u2 = String(data: data[offset..<end], encoding: .utf8) ?? ""
                    offset = end
                } else if fn == 5, wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    let lenInt = Int(len)
                    guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                    let end = offset + lenInt
                    pkg = String(data: data[offset..<end], encoding: .utf8) ?? ""
                    offset = end
                } else if fn == 6, wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    let lenInt = Int(len)
                    guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                    let end = offset + lenInt
                    ver = String(data: data[offset..<end], encoding: .utf8) ?? ""
                    offset = end
                } else {
                    if wt == 0 { _ = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                        let lenInt = Int(len)
                        guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                        offset += lenInt
                    } else { return nil }
                }
            }
            return DeviceInfo(unknown1: u1, unknown2: u2, packageName: pkg, appVersion: ver)
        }
    }

    public struct Configure: Equatable, Sendable {
        public var code1: Int32
        public var deviceInfo: DeviceInfo?

        public init(code1: Int32 = 0, deviceInfo: DeviceInfo? = nil) {
            self.code1 = code1
            self.deviceInfo = deviceInfo
        }

        public func serialized() -> Data {
            var data = Data()
            if code1 != 0 {
                data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 1, wireType: 0))
                data.append(AndroidTvProtobuf.encodeVarint(UInt64(code1)))
            }
            if let di = deviceInfo {
                let diData = di.serialized()
                data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 2, wireType: 2))
                data.append(AndroidTvProtobuf.encodeVarint(UInt64(diData.count)))
                data.append(diData)
            }
            return data
        }

        public static func parse(from data: Data) -> Configure? {
            var c1: Int32 = 0
            var di: DeviceInfo? = nil
            var offset = 0
            while offset < data.count {
                guard let tag = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { break }
                let fn = Int(tag >> 3)
                let wt = Int(tag & 0x07)
                if fn == 1, wt == 0, let v = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    c1 = Int32(v)
                } else if fn == 2, wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                    let lenInt = Int(len)
                    guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                    let end = offset + lenInt
                    di = DeviceInfo.parse(from: Data(data[offset..<end]))
                    offset = end
                } else {
                    if wt == 0 { _ = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) }
                    else if wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) {
                        let lenInt = Int(len)
                        guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                        offset += lenInt
                    } else { return nil }
                }
            }
            return Configure(code1: c1, deviceInfo: di)
        }
    }

    public var configure: Configure?
    public var setActive: SetActive?
    public var error: Data?
    public var pingRequest: PingRequest?
    public var pingResponse: PingResponse?
    public var keyInject: KeyInject?
    public var start: Start?

    public init(
        configure: Configure? = nil,
        setActive: SetActive? = nil,
        error: Data? = nil,
        pingRequest: PingRequest? = nil,
        pingResponse: PingResponse? = nil,
        keyInject: KeyInject? = nil,
        start: Start? = nil
    ) {
        self.configure = configure
        self.setActive = setActive
        self.error = error
        self.pingRequest = pingRequest
        self.pingResponse = pingResponse
        self.keyInject = keyInject
        self.start = start
    }

    public func serialized() -> Data {
        var data = Data()
        if let cfg = configure {
            let cfgData = cfg.serialized()
            data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 1, wireType: 2))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(cfgData.count)))
            data.append(cfgData)
        }
        if let sa = setActive {
            let saData = sa.serialized()
            data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 2, wireType: 2))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(saData.count)))
            data.append(saData)
        }
        if let err = error {
            data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 3, wireType: 2))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(err.count)))
            data.append(err)
        }
        if let pr = pingRequest {
            let prData = pr.serialized()
            data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 8, wireType: 2))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(prData.count)))
            data.append(prData)
        }
        if let pres = pingResponse {
            let presData = pres.serialized()
            data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 9, wireType: 2))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(presData.count)))
            data.append(presData)
        }
        if let ki = keyInject {
            let kiData = ki.serialized()
            data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 10, wireType: 2))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(kiData.count)))
            data.append(kiData)
        }
        if let st = start {
            let stData = st.serialized()
            data.append(AndroidTvProtobuf.encodeTag(fieldNumber: 40, wireType: 2))
            data.append(AndroidTvProtobuf.encodeVarint(UInt64(stData.count)))
            data.append(stData)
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
                let lenInt = Int(len)
                guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                let end = offset + lenInt
                msg.configure = Configure.parse(from: Data(data[offset..<end]))
                offset = end
            case 2:
                guard wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                let lenInt = Int(len)
                guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                let end = offset + lenInt
                msg.setActive = SetActive.parse(from: Data(data[offset..<end]))
                offset = end
            case 3:
                guard wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                let lenInt = Int(len)
                guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                let end = offset + lenInt
                msg.error = Data(data[offset..<end])
                offset = end
            case 8:
                guard wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                let lenInt = Int(len)
                guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                let end = offset + lenInt
                msg.pingRequest = PingRequest.parse(from: Data(data[offset..<end]))
                offset = end
            case 9:
                guard wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                let lenInt = Int(len)
                guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                let end = offset + lenInt
                msg.pingResponse = PingResponse.parse(from: Data(data[offset..<end]))
                offset = end
            case 10:
                guard wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                let lenInt = Int(len)
                guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                let end = offset + lenInt
                msg.keyInject = KeyInject.parse(from: Data(data[offset..<end]))
                offset = end
            case 40:
                guard wt == 2, let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                let lenInt = Int(len)
                guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                let end = offset + lenInt
                msg.start = Start.parse(from: Data(data[offset..<end]))
                offset = end
            default:
                if wt == 0 {
                    _ = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset)
                } else if wt == 2 {
                    guard let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else { return nil }
                    let lenInt = Int(len)
                    guard lenInt >= 0, offset + lenInt <= data.count else { return nil }
                    offset += lenInt
                } else {
                    return nil
                }
            }
        }
        return msg
    }

    public static func handleIncomingMessage(_ message: AndroidTvRemoteMessage, configuredCode1: Int32 = 611) -> AndroidTvRemoteMessage? {
        if let pr = message.pingRequest {
            return AndroidTvRemoteMessage(pingResponse: PingResponse(val1: pr.val1))
        }
        if let cfg = message.configure {
            let resCode = 611 & cfg.code1
            let deviceInfo = DeviceInfo(unknown1: 1, unknown2: "1", packageName: "atvremote", appVersion: "1.0.0")
            return AndroidTvRemoteMessage(configure: Configure(code1: resCode, deviceInfo: deviceInfo))
        }
        if let _ = message.setActive {
            return AndroidTvRemoteMessage(setActive: SetActive(active: configuredCode1))
        }
        return nil
    }
}
