import Foundation

public class TvDeviceStore {
    public var devices: [SavedTvDevice]
    public var isPremium: Bool
    public var maxFreeDevices: Int = 1

    public init(devices: [SavedTvDevice] = [], isPremium: Bool = false) {
        self.devices = devices
        self.isPremium = isPremium
    }

    public enum StoreError: Error, Equatable {
        case freeTierLimitReached
        case deviceNotFound
    }

    public func addDevice(_ device: SavedTvDevice) throws {
        if !isPremium && devices.count >= maxFreeDevices {
            throw StoreError.freeTierLimitReached
        }
        var newDevice = device
        if devices.isEmpty || devices.allSatisfy({ !$0.isActive }) {
            newDevice.isActive = true
        }
        devices.append(newDevice)
    }

    @discardableResult
    public func removeDevice(id: String) throws -> SavedTvDevice {
        guard let index = devices.firstIndex(where: { $0.id == id }) else {
            throw StoreError.deviceNotFound
        }
        let removed = devices.remove(at: index)
        if removed.isActive, let first = devices.first {
            activateDevice(id: first.id)
        }
        return removed
    }

    public func renameDevice(id: String, newName: String) throws {
        guard let index = devices.firstIndex(where: { $0.id == id }) else {
            throw StoreError.deviceNotFound
        }
        devices[index].name = newName
    }

    public func activateDevice(id: String) {
        for i in 0..<devices.count {
            devices[i].isActive = (devices[i].id == id)
        }
    }
}
