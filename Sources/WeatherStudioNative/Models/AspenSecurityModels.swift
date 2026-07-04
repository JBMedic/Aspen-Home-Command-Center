import Foundation

struct AspenSecuritySnapshot: Identifiable, Equatable {
    var id: String { "aspen-security" }
    var status: String
    var score: Int?
    var bridgeStatus: String?
    var providerCount: Int?
    var deviceCount: Int?
    var cameraCount: Int?
    var eventCount: Int?
    var alertCount: Int?
    var ruleCount: Int?
    var nextAction: String
    var generatedAt: String?
    var apiURL: String
    var checkedAt: Date
    var isLive: Bool

    static func notChecked(apiURL: String = "http://127.0.0.1:4788") -> AspenSecuritySnapshot {
        AspenSecuritySnapshot(
            status: "not checked",
            score: nil,
            bridgeStatus: nil,
            providerCount: nil,
            deviceCount: nil,
            cameraCount: nil,
            eventCount: nil,
            alertCount: nil,
            ruleCount: nil,
            nextAction: "Check Aspen Security Live Core.",
            generatedAt: nil,
            apiURL: apiURL,
            checkedAt: Date(),
            isLive: false
        )
    }

    static func offline(message: String, apiURL: String = "http://127.0.0.1:4788") -> AspenSecuritySnapshot {
        AspenSecuritySnapshot(
            status: "offline",
            score: nil,
            bridgeStatus: "not connected",
            providerCount: nil,
            deviceCount: nil,
            cameraCount: nil,
            eventCount: nil,
            alertCount: nil,
            ruleCount: nil,
            nextAction: message,
            generatedAt: nil,
            apiURL: apiURL,
            checkedAt: Date(),
            isLive: false
        )
    }
}

struct AspenSecurityHealthPayload: Decodable {
    var status: String?
    var score: Int?
    var bridge: String?
    var providers: Int?
    var devices: Int?
    var cameras: Int?
    var events: Int?
    var alerts: Int?
    var rules: Int?
    var nextAction: String?
    var generatedAt: String?
    var apiURL: String?

    enum CodingKeys: String, CodingKey {
        case status
        case score
        case bridge
        case providers
        case devices
        case cameras
        case events
        case alerts
        case rules
        case nextAction
        case generatedAt
        case apiURL
        case apiUrl
        case api
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        status = try container.decodeIfPresent(String.self, forKey: .status)
        score = try container.decodeFlexibleIntIfPresent(forKey: .score)
        bridge = try container.decodeIfPresent(String.self, forKey: .bridge)
        providers = try container.decodeFlexibleIntIfPresent(forKey: .providers)
        devices = try container.decodeFlexibleIntIfPresent(forKey: .devices)
        cameras = try container.decodeFlexibleIntIfPresent(forKey: .cameras)
        events = try container.decodeFlexibleIntIfPresent(forKey: .events)
        alerts = try container.decodeFlexibleIntIfPresent(forKey: .alerts)
        rules = try container.decodeFlexibleIntIfPresent(forKey: .rules)
        nextAction = try container.decodeIfPresent(String.self, forKey: .nextAction)
        generatedAt = try container.decodeIfPresent(String.self, forKey: .generatedAt)
        apiURL = try container.decodeIfPresent(String.self, forKey: .apiURL)
            ?? container.decodeIfPresent(String.self, forKey: .apiUrl)
            ?? container.decodeIfPresent(String.self, forKey: .api)
    }

    func snapshot(defaultAPIURL: String) -> AspenSecuritySnapshot {
        AspenSecuritySnapshot(
            status: status ?? "unknown",
            score: score,
            bridgeStatus: bridge,
            providerCount: providers,
            deviceCount: devices,
            cameraCount: cameras,
            eventCount: events,
            alertCount: alerts,
            ruleCount: rules,
            nextAction: nextAction ?? "Review Aspen Security Live Core.",
            generatedAt: generatedAt,
            apiURL: apiURL ?? defaultAPIURL,
            checkedAt: Date(),
            isLive: true
        )
    }
}

enum AspenSecuritySurfaceSource: String, Equatable {
    case notChecked
    case liveCoreAPI
    case localSnapshot
    case unavailable

    var label: String {
        switch self {
        case .notChecked: return "Not Checked"
        case .liveCoreAPI: return "Live Core API"
        case .localSnapshot: return "Local Snapshot"
        case .unavailable: return "Unavailable"
        }
    }
}

struct AspenSecurityProviderRecord: Identifiable, Equatable {
    var id: String
    var label: String
    var status: String
    var authState: String?
    var mode: String?
    var deviceCount: Int
    var routineCount: Int
    var lastGoodAt: String?
    var note: String?
    var error: String?
    var nextAction: String?

    var normalizedID: String {
        Self.normalized(id)
    }

    var normalizedStatus: String {
        Self.normalized(status)
    }

    var effectiveAuthState: String {
        authState ?? status
    }

    var isConnected: Bool {
        ["connected", "healthy", "live", "ok"].contains(normalizedStatus)
    }

    var needsAuth: Bool {
        let auth = Self.normalized(effectiveAuthState)
        return auth.contains("auth") || auth.contains("login") || auth.contains("2fa")
    }

    var isConfigured: Bool {
        !["notconfigured", "setupneeded", "missing"].contains(normalizedStatus)
    }

    var displayStatus: String {
        Self.titleize(status)
    }

    static func from(_ dictionary: [String: Any], fallbackID: String) -> AspenSecurityProviderRecord {
        let id = dictionary.stringValue(for: ["id", "key", "provider", "name"]) ?? fallbackID
        return AspenSecurityProviderRecord(
            id: id,
            label: dictionary.stringValue(for: ["label", "title", "name"]) ?? Self.titleize(id),
            status: dictionary.stringValue(for: ["status", "state", "authState"]) ?? "unknown",
            authState: dictionary.stringValue(for: ["authState", "auth", "authorization"]),
            mode: dictionary.stringValue(for: ["mode", "accessMode", "controlMode"]),
            deviceCount: dictionary.intValue(for: ["devices", "deviceCount"]) ?? 0,
            routineCount: dictionary.intValue(for: ["routines", "routineCount"]) ?? 0,
            lastGoodAt: dictionary.stringValue(for: ["lastGoodAt", "lastSeenAt", "updatedAt"]),
            note: dictionary.stringValue(for: ["note", "detail", "summary"]),
            error: dictionary.stringValue(for: ["error", "lastError"]),
            nextAction: dictionary.stringValue(for: ["nextAction", "action", "setupAction"])
        )
    }

    static func normalized(_ value: String) -> String {
        value
            .lowercased()
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")
    }

    static func titleize(_ value: String) -> String {
        value
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "-", with: " ")
            .split(separator: " ")
            .map { $0.prefix(1).uppercased() + $0.dropFirst() }
            .joined(separator: " ")
    }
}

struct AspenSecurityDeviceRecord: Identifiable, Equatable {
    var id: String
    var name: String
    var provider: String
    var type: String
    var online: Bool?
    var battery: Int?
    var rawStatus: String?
    var source: String?
    var lastUpdated: String?
    var model: String?
    var signalStrength: Int?
    var lastMotionAt: String?
    var lastDingAt: String?
    var streamURL: String?
    var snapshotURL: String?
    var liveViewURL: String?

    var isRing: Bool {
        let providerKey = AspenSecurityProviderRecord.normalized(provider)
        let nameKey = AspenSecurityProviderRecord.normalized(name)
        return providerKey.contains("ring") || nameKey.contains("ring")
    }

    var isCameraLike: Bool {
        let key = AspenSecurityProviderRecord.normalized(type + " " + name + " " + provider)
        return key.contains("camera") || key.contains("cam") || key.contains("doorbell") || key.contains("video")
    }

    var isSensorLike: Bool {
        let key = AspenSecurityProviderRecord.normalized(type + " " + name)
        return key.contains("sensor") || key.contains("motion") || key.contains("contact")
    }

    var isBatteryLow: Bool {
        guard let battery else { return false }
        return battery <= 20
    }

    var statusLabel: String {
        if let online {
            return online ? "Online" : "Offline"
        }
        if let rawStatus, !rawStatus.isEmpty {
            return AspenSecurityProviderRecord.titleize(rawStatus)
        }
        return "Unknown"
    }

    static func from(_ dictionary: [String: Any], fallbackID: String) -> AspenSecurityDeviceRecord {
        AspenSecurityDeviceRecord(
            id: dictionary.stringValue(for: ["id", "deviceId", "uuid"]) ?? fallbackID,
            name: dictionary.stringValue(for: ["name", "label", "title"]) ?? "Ring Device",
            provider: dictionary.stringValue(for: ["provider", "providerKey", "source"]) ?? "ring",
            type: dictionary.stringValue(for: ["type", "kind", "deviceType"]) ?? "unknown",
            online: dictionary.boolValue(for: ["online", "isOnline", "connected"]),
            battery: dictionary.intValue(for: ["battery", "batteryLevel"]),
            rawStatus: dictionary.stringValue(for: ["status", "rawStatus", "state"]),
            source: dictionary.stringValue(for: ["source", "sourceFeed"]),
            lastUpdated: dictionary.stringValue(for: ["lastUpdated", "lastActivity", "lastNotificationAt", "updatedAt"]),
            model: dictionary.stringValue(for: ["model", "firmware", "firmwareVersion"]),
            signalStrength: dictionary.intValue(for: ["rssi", "signalStrength"]),
            lastMotionAt: dictionary.stringValue(for: ["lastMotionAt", "lastMotion"]),
            lastDingAt: dictionary.stringValue(for: ["lastDingAt", "lastDing"]),
            streamURL: dictionary.stringValue(for: ["streamURL", "streamUrl", "liveStreamURL", "liveStreamUrl", "hlsURL", "hlsUrl", "rtspURL", "rtspUrl"]),
            snapshotURL: dictionary.stringValue(for: ["snapshotURL", "snapshotUrl", "imageURL", "imageUrl"]),
            liveViewURL: dictionary.stringValue(for: ["liveViewURL", "liveViewUrl", "appURL", "appUrl"])
        )
    }
}

struct AspenSecurityEventRecord: Identifiable, Equatable {
    var id: String
    var at: String?
    var provider: String?
    var type: String?
    var message: String
    var severity: String?
    var sourceFeed: String?

    var isRing: Bool {
        let providerKey = AspenSecurityProviderRecord.normalized(provider ?? "")
        let messageKey = AspenSecurityProviderRecord.normalized(message)
        return providerKey.contains("ring") || messageKey.contains("ring")
    }

    static func from(_ dictionary: [String: Any], fallbackID: String) -> AspenSecurityEventRecord {
        AspenSecurityEventRecord(
            id: dictionary.stringValue(for: ["id", "eventId"]) ?? fallbackID,
            at: dictionary.stringValue(for: ["at", "timestamp", "createdAt"]),
            provider: dictionary.stringValue(for: ["provider", "providerKey"]),
            type: dictionary.stringValue(for: ["type", "event", "kind"]),
            message: dictionary.stringValue(for: ["message", "detail", "title"]) ?? "Security event",
            severity: dictionary.stringValue(for: ["severity", "level"]),
            sourceFeed: dictionary.stringValue(for: ["sourceFeed", "source"])
        )
    }
}

struct AspenSecurityAlertRecord: Identifiable, Equatable {
    var id: String
    var severity: String
    var title: String
    var detail: String
    var nextAction: String?
    var source: String?
    var at: String?

    var isRing: Bool {
        let joined = "\(title) \(detail) \(source ?? "")"
        return AspenSecurityProviderRecord.normalized(joined).contains("ring")
    }

    static func from(_ dictionary: [String: Any], fallbackID: String) -> AspenSecurityAlertRecord {
        AspenSecurityAlertRecord(
            id: dictionary.stringValue(for: ["id", "alertId"]) ?? fallbackID,
            severity: dictionary.stringValue(for: ["severity", "level"]) ?? "info",
            title: dictionary.stringValue(for: ["title", "event"]) ?? "Security alert",
            detail: dictionary.stringValue(for: ["detail", "message", "description"]) ?? "Review Aspen Security.",
            nextAction: dictionary.stringValue(for: ["nextAction", "action"]),
            source: dictionary.stringValue(for: ["source", "sourceFeed"]),
            at: dictionary.stringValue(for: ["at", "timestamp", "createdAt"])
        )
    }
}

struct AspenRingIntegrationSnapshot: Identifiable, Equatable {
    var id: String { "ring-integration" }
    var source: AspenSecuritySurfaceSource
    var provider: AspenSecurityProviderRecord?
    var devices: [AspenSecurityDeviceRecord]
    var cameras: [AspenSecurityDeviceRecord]
    var events: [AspenSecurityEventRecord]
    var alerts: [AspenSecurityAlertRecord]
    var checkedAt: Date
    var sourcePath: String?
    var message: String

    static func notChecked() -> AspenRingIntegrationSnapshot {
        AspenRingIntegrationSnapshot(
            source: .notChecked,
            provider: nil,
            devices: [],
            cameras: [],
            events: [],
            alerts: [],
            checkedAt: Date(),
            sourcePath: nil,
            message: "Check the Aspen Security Ring bridge."
        )
    }

    static func unavailable(message: String) -> AspenRingIntegrationSnapshot {
        AspenRingIntegrationSnapshot(
            source: .unavailable,
            provider: nil,
            devices: [],
            cameras: [],
            events: [],
            alerts: [],
            checkedAt: Date(),
            sourcePath: nil,
            message: message
        )
    }

    var ringDevices: [AspenSecurityDeviceRecord] {
        devices.filter(\.isRing)
    }

    var ringCameras: [AspenSecurityDeviceRecord] {
        let combined = cameras + ringDevices.filter(\.isCameraLike)
        var seen = Set<String>()
        return combined.filter { seen.insert($0.id).inserted }
    }

    var doorbellCount: Int {
        ringDevices.filter {
            AspenSecurityProviderRecord.normalized($0.type + " " + $0.name).contains("doorbell")
        }.count
    }

    var sensorCount: Int {
        ringDevices.filter(\.isSensorLike).count
    }

    var onlineCount: Int {
        ringDevices.filter { $0.online == true }.count
    }

    var lowBatteryCount: Int {
        ringDevices.filter(\.isBatteryLow).count
    }

    var ringEvents: [AspenSecurityEventRecord] {
        events.filter(\.isRing)
    }

    var ringAlerts: [AspenSecurityAlertRecord] {
        alerts.filter(\.isRing)
    }

    var providerStatus: String {
        provider?.status ?? (source == .unavailable ? "offline" : "not-configured")
    }

    var providerStatusTitle: String {
        AspenSecurityProviderRecord.titleize(providerStatus)
    }

    var readinessLabel: String {
        guard source != .notChecked else { return "Not Checked" }
        guard source != .unavailable else { return "Offline" }
        guard let provider else { return "No Provider" }
        if provider.isConnected { return "Monitoring" }
        if provider.needsAuth { return "Auth Required" }
        if !provider.isConfigured { return "Not Configured" }
        return provider.displayStatus
    }

    var readinessSymbol: String {
        guard source != .unavailable else { return "wifi.slash" }
        guard let provider else { return "bell.slash.fill" }
        if provider.isConnected { return "bell.and.waves.left.and.right.fill" }
        if provider.needsAuth { return "person.badge.key.fill" }
        if !provider.isConfigured { return "wrench.and.screwdriver.fill" }
        return "bell.badge.fill"
    }

    var readinessDetail: String {
        guard source != .notChecked else { return "Ring has not been checked yet." }
        guard source != .unavailable else { return message }
        guard let provider else { return "No Ring provider was found in the Aspen Security snapshot." }
        if provider.isConnected {
            return "Ring is available for camera, ding, motion, and alarm monitoring."
        }
        if provider.needsAuth {
            return provider.nextAction ?? "Open Aspen Security, connect Ring, complete 2FA if prompted, then refresh the bridge."
        }
        if !provider.isConfigured {
            return provider.nextAction ?? "Configure Ring in Aspen Security before treating it as a live camera provider."
        }
        return provider.nextAction ?? provider.note ?? message
    }

    var modeLabel: String {
        provider?.mode.map(AspenSecurityProviderRecord.titleize) ?? "Monitoring"
    }

    var sourceDetail: String {
        if let sourcePath {
            return "\(source.label) · \(sourcePath)"
        }
        return source.label
    }
}

private extension KeyedDecodingContainer {
    func decodeFlexibleIntIfPresent(forKey key: Key) throws -> Int? {
        if let value = try decodeIfPresent(Int.self, forKey: key) {
            return value
        }

        if let value = try decodeIfPresent(Double.self, forKey: key) {
            return Int(value.rounded())
        }

        if let value = try decodeIfPresent(String.self, forKey: key) {
            return Int(value.trimmingCharacters(in: .whitespacesAndNewlines))
        }

        return nil
    }
}

extension Dictionary where Key == String, Value == Any {
    func stringValue(for keys: [String]) -> String? {
        for key in keys {
            guard let value = self[key] else { continue }
            if let string = value as? String {
                let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { return trimmed }
            }
            if let number = value as? NSNumber {
                return number.stringValue
            }
        }
        return nil
    }

    func intValue(for keys: [String]) -> Int? {
        for key in keys {
            guard let value = self[key] else { continue }
            if let int = value as? Int { return int }
            if let double = value as? Double { return Int(double.rounded()) }
            if let number = value as? NSNumber { return number.intValue }
            if let string = value as? String,
               let int = Int(string.trimmingCharacters(in: .whitespacesAndNewlines)) {
                return int
            }
        }
        return nil
    }

    func boolValue(for keys: [String]) -> Bool? {
        for key in keys {
            guard let value = self[key] else { continue }
            if let bool = value as? Bool { return bool }
            if let number = value as? NSNumber { return number.boolValue }
            if let string = value as? String {
                let lower = string.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if ["true", "yes", "1", "online", "connected"].contains(lower) { return true }
                if ["false", "no", "0", "offline", "disconnected"].contains(lower) { return false }
            }
        }
        return nil
    }
}
