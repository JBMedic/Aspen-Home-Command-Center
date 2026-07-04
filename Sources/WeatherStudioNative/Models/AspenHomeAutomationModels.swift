import Foundation

struct AspenHomeAutomationSnapshot: Identifiable, Equatable {
    var id: String { "aspen-home-automation" }
    var source: AspenSecuritySurfaceSource
    var mode: String?
    var bridgeStatus: String?
    var readOnly: Bool?
    var fakeDataAllowed: Bool?
    var updatedAt: String?
    var healthStatus: String?
    var providers: [AspenSecurityProviderRecord]
    var devices: [AspenSecurityDeviceRecord]
    var doorLocks: [AspenHomeDoorLockRecord]
    var routines: [AspenHomeRoutineRecord]
    var events: [AspenSecurityEventRecord]
    var checkedAt: Date
    var sourcePath: String?
    var message: String

    static func notChecked() -> AspenHomeAutomationSnapshot {
        AspenHomeAutomationSnapshot(
            source: .notChecked,
            mode: nil,
            bridgeStatus: nil,
            readOnly: nil,
            fakeDataAllowed: nil,
            updatedAt: nil,
            healthStatus: nil,
            providers: [],
            devices: [],
            doorLocks: [],
            routines: [],
            events: [],
            checkedAt: Date(),
            sourcePath: nil,
            message: "Check the Aspen Home bridge."
        )
    }

    static func unavailable(message: String) -> AspenHomeAutomationSnapshot {
        AspenHomeAutomationSnapshot(
            source: .unavailable,
            mode: nil,
            bridgeStatus: "missing",
            readOnly: nil,
            fakeDataAllowed: nil,
            updatedAt: nil,
            healthStatus: nil,
            providers: [],
            devices: [],
            doorLocks: [],
            routines: [],
            events: [],
            checkedAt: Date(),
            sourcePath: nil,
            message: message
        )
    }

    var connectedProviders: [AspenSecurityProviderRecord] {
        providers.filter(\.isConnected)
    }

    var providersNeedingAttention: [AspenSecurityProviderRecord] {
        providers.filter { provider in
            provider.needsAuth || !provider.isConnected || provider.error != nil
        }
    }

    var controllableProviders: [AspenSecurityProviderRecord] {
        providers.filter { provider in
            let mode = AspenSecurityProviderRecord.normalized(provider.mode ?? "")
            return provider.isConnected && (mode.contains("localcontrol") || mode.contains("routine"))
        }
    }

    var lightAndPlugDevices: [AspenSecurityDeviceRecord] {
        devices.filter { device in
            let key = AspenSecurityProviderRecord.normalized("\(device.type) \(device.name)")
            return key.contains("light") || key.contains("plug") || key.contains("switch") || key.contains("bulb") || key.contains("outlet") || key.contains("dimmer")
        }
    }

    var sensorDevices: [AspenSecurityDeviceRecord] {
        devices.filter(\.isSensorLike)
    }

    var onlineDeviceCount: Int {
        devices.filter { $0.online == true }.count
    }

    var lowBatteryCount: Int {
        devices.filter(\.isBatteryLow).count + doorLocks.filter(\.isBatteryLow).count
    }

    var readinessLabel: String {
        if source == .notChecked { return "Not Checked" }
        if source == .unavailable { return "Missing" }
        if fakeDataAllowed == true { return "Blocked" }
        if bridgeStatus == "healthy" || healthStatus == "healthy" { return "Healthy" }
        if bridgeStatus == "stale" { return "Stale" }
        if !connectedProviders.isEmpty { return "Partial" }
        return AspenSecurityProviderRecord.titleize(bridgeStatus ?? "Review")
    }

    var readinessDetail: String {
        if source == .unavailable { return message }
        if fakeDataAllowed == true { return "Fake data is enabled. Do not treat this as a live home automation surface." }
        if let updatedAt { return "Bridge updated \(updatedAt)." }
        return message
    }

    var modeLabel: String {
        AspenSecurityProviderRecord.titleize(mode ?? "local first")
    }

    var sourceDetail: String {
        if let sourcePath {
            return "\(source.label) · \(sourcePath)"
        }
        return source.label
    }
}

struct AspenHomeDoorLockRecord: Identifiable, Equatable {
    var id: String
    var name: String
    var provider: String?
    var online: Bool?
    var locked: Bool?
    var lockState: String?
    var battery: Int?
    var rawStatus: String?
    var lastUpdated: String?

    var isBatteryLow: Bool {
        guard let battery else { return false }
        return battery <= 20
    }

    var statusLabel: String {
        if let lockState, !lockState.isEmpty {
            return AspenSecurityProviderRecord.titleize(lockState)
        }
        if let locked {
            return locked ? "Locked" : "Unlocked"
        }
        if let rawStatus, !rawStatus.isEmpty {
            return AspenSecurityProviderRecord.titleize(rawStatus)
        }
        return "Unknown"
    }

    static func from(_ dictionary: [String: Any], fallbackID: String) -> AspenHomeDoorLockRecord {
        AspenHomeDoorLockRecord(
            id: dictionary.stringValue(for: ["id", "deviceId", "uuid"]) ?? fallbackID,
            name: dictionary.stringValue(for: ["name", "label", "title"]) ?? "Door lock",
            provider: dictionary.stringValue(for: ["provider", "providerKey", "source"]),
            online: dictionary.boolValue(for: ["online", "isOnline", "connected"]),
            locked: dictionary.boolValue(for: ["locked", "isLocked"]),
            lockState: dictionary.stringValue(for: ["lockState", "state"]),
            battery: dictionary.intValue(for: ["battery", "batteryLevel"]),
            rawStatus: dictionary.stringValue(for: ["status", "rawStatus"]),
            lastUpdated: dictionary.stringValue(for: ["lastUpdated", "updatedAt", "lastActivity"])
        )
    }
}

struct AspenHomeRoutineRecord: Identifiable, Equatable {
    var id: String
    var name: String
    var provider: String?
    var enabled: Bool?
    var trigger: String?
    var lastRunAt: String?
    var rawStatus: String?

    var statusLabel: String {
        if let enabled {
            return enabled ? "Enabled" : "Disabled"
        }
        if let rawStatus, !rawStatus.isEmpty {
            return AspenSecurityProviderRecord.titleize(rawStatus)
        }
        return "Unknown"
    }

    static func from(_ dictionary: [String: Any], fallbackID: String) -> AspenHomeRoutineRecord {
        AspenHomeRoutineRecord(
            id: dictionary.stringValue(for: ["id", "routineId", "uuid"]) ?? fallbackID,
            name: dictionary.stringValue(for: ["name", "label", "title"]) ?? "Automation routine",
            provider: dictionary.stringValue(for: ["provider", "providerKey", "source"]),
            enabled: dictionary.boolValue(for: ["enabled", "isEnabled", "active"]),
            trigger: dictionary.stringValue(for: ["trigger", "triggerType", "condition"]),
            lastRunAt: dictionary.stringValue(for: ["lastRunAt", "lastActivity", "updatedAt"]),
            rawStatus: dictionary.stringValue(for: ["status", "state"])
        )
    }
}

extension Dictionary where Key == String, Value == Any {
    func dictionaryValue(for key: String) -> [String: Any]? {
        self[key] as? [String: Any]
    }

    func arrayOfDictionaries(for key: String) -> [[String: Any]] {
        self[key] as? [[String: Any]] ?? []
    }
}
