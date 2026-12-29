import Foundation
#if canImport(Combine)
import Combine
public class TvDeviceStoreBase: ObservableObject, @unchecked Sendable {
    public init() {}
}
#else
public class TvDeviceStoreBase: @unchecked Sendable {
    public init() {}
}
#endif

public final class TvDeviceStore: TvDeviceStoreBase, @unchecked Sendable {
    public static let shared = TvDeviceStore()
    private let userDefaultsKey = "saved_tv_devices_list"

    #if canImport(Combine)
    @Published public var devices: [SavedTvDevice] {
        didSet {
            saveToUserDefaults()
        }
    }

    @Published public var isPremium: Bool {
        didSet {
            #if canImport(Foundation)
            UserDefaults.standard.set(isPremium, forKey: "is_premium_user")
            #endif
        }
    }
    #else
    public var devices: [SavedTvDevice] {
        didSet {
            saveToUserDefaults()
        }
    }

    public var isPremium: Bool {
        didSet {
            #if canImport(Foundation)
            UserDefaults.standard.set(isPremium, forKey: "is_premium_user")
            #endif
        }
    }
    #endif

    public var maxFreeDevices: Int = 1

    public init(isPremium: Bool? = nil) {
        #if canImport(Foundation)
        let initialPremium: Bool
        if let initial = isPremium {
            initialPremium = initial
            UserDefaults.standard.set(initial, forKey: "is_premium_user")
        } else {
            initialPremium = UserDefaults.standard.bool(forKey: "is_premium_user")
        }
        #else
        let initialPremium = isPremium ?? false
        #endif

        #if canImport(Combine)
        self.isPremium = initialPremium
        #else
        self.isPremium = initialPremium
        #endif

        #if canImport(Foundation)
        if let data = UserDefaults.standard.data(forKey: userDefaultsKey),
           let decoded = try? JSONDecoder().decode([SavedTvDevice].self, from: data) {
            self.devices = decoded
        } else {
            self.devices = []
        }
        #else
        self.devices = []
        #endif

        super.init()
    }

    private func saveToUserDefaults() {
        #if canImport(Foundation)
        if let encoded = try? JSONEncoder().encode(devices) {
            UserDefaults.standard.set(encoded, forKey: userDefaultsKey)
        }
        #endif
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
        } else {
            for i in 0..<current.count {
                current[i].isActive = false
            }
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

    public func updateDeviceIp(id: String, ipAddress: String) {
        var current = devices
        if let index = current.firstIndex(where: { $0.id == id }) {
            current[index].ipAddress = ipAddress
            devices = current
        }
    }

    public func updateActiveDeviceIp(_ ipAddress: String) {
        var current = devices
        if let index = current.firstIndex(where: { $0.isActive }) {
            current[index].ipAddress = ipAddress
            devices = current
        } else if let firstIndex = current.indices.first {
            current[firstIndex].ipAddress = ipAddress
            current[firstIndex].isActive = true
            devices = current
        } else {
            let newDev = SavedTvDevice(name: "Smart TV", ipAddress: ipAddress, protocolType: "samsung", isActive: true)
            try? addDevice(newDev)
        }
    }

    public func activateDevice(id: String) {
        var current = devices
        for i in 0..<current.count {
            current[i].isActive = (current[i].id == id)
        }
        devices = current
    }
}
