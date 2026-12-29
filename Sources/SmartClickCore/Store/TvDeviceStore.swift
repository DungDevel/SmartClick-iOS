import Foundation

public final class TvDeviceStore: @unchecked Sendable {
    public static let shared = TvDeviceStore()
    private let userDefaultsKey = "saved_tv_devices_list"

    public var devices: [SavedTvDevice] {
        get {
            #if canImport(Foundation)
            guard let data = UserDefaults.standard.data(forKey: userDefaultsKey),
                  let decoded = try? JSONDecoder().decode([SavedTvDevice].self, from: data) else {
                return []
            }
            return decoded
            #else
            return []
            #endif
        }
        set {
            #if canImport(Foundation)
            if let encoded = try? JSONEncoder().encode(newValue) {
                UserDefaults.standard.set(encoded, forKey: userDefaultsKey)
            }
            #endif
        }
    }

    public var isPremium: Bool {
        get {
            #if canImport(Foundation)
            return UserDefaults.standard.bool(forKey: "is_premium_user")
            #else
            return false
            #endif
        }
        set {
            #if canImport(Foundation)
            UserDefaults.standard.set(newValue, forKey: "is_premium_user")
            #endif
        }
    }

    public var maxFreeDevices: Int = 1

    public init(isPremium: Bool = false) {
        self.isPremium = isPremium
    }

    public enum StoreError: Error, Equatable {
        case freeTierLimitReached
        case deviceNotFound
    }

    public func addDevice(_ device: SavedTvDevice) throws {
        var current = devices
        if !isPremium && current.count >= maxFreeDevices {
            throw StoreError.freeTierLimitReached
        }
        var newDevice = device
        if current.isEmpty || current.allSatisfy({ !$0.isActive }) {
            newDevice.isActive = true
        }
        current.append(newDevice)
        devices = current
    }

    @discardableResult
    public func removeDevice(id: String) throws -> SavedTvDevice {
        var current = devices
        guard let index = current.firstIndex(where: { $0.id == id }) else {
            throw StoreError.deviceNotFound
        }
        let removed = current.remove(at: index)
        if removed.isActive, let first = current.first {
            var updatedFirst = first
            updatedFirst.isActive = true
            current[0] = updatedFirst
        }
        devices = current
        return removed
    }

    public func renameDevice(id: String, newName: String) throws {
        var current = devices
        guard let index = current.firstIndex(where: { $0.id == id }) else {
            throw StoreError.deviceNotFound
        }
        current[index].name = newName
        devices = current
    }

    public func activateDevice(id: String) {
        var current = devices
        for i in 0..<current.count {
            current[i].isActive = (current[i].id == id)
        }
        devices = current
    }
}
