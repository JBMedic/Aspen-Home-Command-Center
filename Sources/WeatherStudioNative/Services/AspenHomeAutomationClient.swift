import Foundation

struct AspenHomeAutomationClient {
    func fetchSnapshot() async -> AspenHomeAutomationSnapshot {
        await Task.detached(priority: .utility) {
            Self.loadSnapshot()
        }.value
    }

    private static func loadSnapshot() -> AspenHomeAutomationSnapshot {
        if let homeURL = newestExistingURL(from: homeIntegrationCandidates),
           let home = readDictionary(homeURL) {
            return buildHomeSnapshot(home: home, homeURL: homeURL)
        }

        if let securitySnapshot = buildSecurityAPIFallbackSnapshot() {
            return securitySnapshot
        }

        return .unavailable(message: "No Aspen home automation bridge file was found. Start or refresh the Aspen Home bridge, then reload this panel.")
    }

    private static func buildHomeSnapshot(home: [String: Any], homeURL: URL) -> AspenHomeAutomationSnapshot {
        let bridge = home.dictionaryValue(for: "bridge") ?? [:]
        let healthURL = siblingURL(named: "aspen-home-health.json", near: homeURL)
        let health = healthURL.flatMap(readDictionary)
        let providerSource = bridge.dictionaryValue(for: "providers")
            ?? health?.dictionaryValue(for: "providers")
            ?? [:]

        let providers = buildProviders(from: providerSource)
        let devices = home.arrayOfDictionaries(for: "devices").enumerated().map {
            AspenSecurityDeviceRecord.from($1, fallbackID: "home-device-\($0)")
        }
        let doorLocks = home.arrayOfDictionaries(for: "doorLocks").enumerated().map {
            AspenHomeDoorLockRecord.from($1, fallbackID: "door-lock-\($0)")
        }
        let routines = home.arrayOfDictionaries(for: "routines").enumerated().map {
            AspenHomeRoutineRecord.from($1, fallbackID: "routine-\($0)")
        }
        let events = home.arrayOfDictionaries(for: "events").prefix(80).enumerated().map {
            AspenSecurityEventRecord.from($1, fallbackID: "home-event-\($0)")
        }

        return AspenHomeAutomationSnapshot(
            source: .localSnapshot,
            mode: home.stringValue(for: ["mode"]) ?? health?.stringValue(for: ["mode"]),
            bridgeStatus: bridge.stringValue(for: ["status"]) ?? health?.stringValue(for: ["status"]),
            readOnly: home.boolValue(for: ["readOnly"]) ?? health?.boolValue(for: ["readOnly"]),
            fakeDataAllowed: home.boolValue(for: ["fakeDataAllowed"]) ?? health?.boolValue(for: ["fakeDataAllowed"]),
            updatedAt: home.stringValue(for: ["updatedAt"]) ?? health?.stringValue(for: ["updatedAt"]),
            healthStatus: health?.stringValue(for: ["status"]),
            providers: providers,
            devices: devices,
            doorLocks: doorLocks,
            routines: routines,
            events: events,
            checkedAt: Date(),
            sourcePath: homeURL.path,
            message: "Aspen Home bridge loaded from the local home automation snapshot."
        )
    }

    private static func buildSecurityAPIFallbackSnapshot() -> AspenHomeAutomationSnapshot? {
        guard let apiDirectory = newestExistingURL(from: securityAPIDirectoryCandidates) else {
            return nil
        }

        let providers = readArray(apiDirectory.appendingPathComponent("providers.json")).enumerated().map {
            AspenSecurityProviderRecord.from($1, fallbackID: "provider-\($0)")
        }
        let devices = readArray(apiDirectory.appendingPathComponent("devices.json")).enumerated().map {
            AspenSecurityDeviceRecord.from($1, fallbackID: "device-\($0)")
        }
        let events = readArray(apiDirectory.appendingPathComponent("events.json")).prefix(80).enumerated().map {
            AspenSecurityEventRecord.from($1, fallbackID: "event-\($0)")
        }
        let health = readDictionary(apiDirectory.appendingPathComponent("health.json"))

        guard !providers.isEmpty || !devices.isEmpty || !events.isEmpty || health != nil else {
            return nil
        }

        return AspenHomeAutomationSnapshot(
            source: .localSnapshot,
            mode: nil,
            bridgeStatus: health?.stringValue(for: ["bridgeStatus", "bridge", "status"]),
            readOnly: health?.boolValue(for: ["readOnly"]),
            fakeDataAllowed: health?.boolValue(for: ["fakeDataAllowed"]),
            updatedAt: health?.stringValue(for: ["generatedAt", "updatedAt"]),
            healthStatus: health?.stringValue(for: ["status"]),
            providers: providers,
            devices: devices,
            doorLocks: [],
            routines: [],
            events: Array(events),
            checkedAt: Date(),
            sourcePath: apiDirectory.path,
            message: "Aspen Home bridge file was missing, so Aspen Home Command Center used the local Security API provider snapshot."
        )
    }

    private static func buildProviders(from dictionary: [String: Any]) -> [AspenSecurityProviderRecord] {
        let preferredOrder = [
            "guard",
            "alexa",
            "ring",
            "dwello",
            "dwelloViaAlexa",
            "kasaTplink",
            "tuya",
            "homeAssistant",
            "googleHome",
            "hubspace"
        ]

        var seen = Set<String>()
        var records: [AspenSecurityProviderRecord] = []

        for key in preferredOrder {
            guard let raw = dictionary.dictionaryValue(for: key) else { continue }
            records.append(providerRecord(key: key, raw: raw))
            seen.insert(AspenSecurityProviderRecord.normalized(key))
        }

        for key in dictionary.keys.sorted() {
            guard !seen.contains(AspenSecurityProviderRecord.normalized(key)),
                  let raw = dictionary.dictionaryValue(for: key) else {
                continue
            }
            records.append(providerRecord(key: key, raw: raw))
        }

        return records
    }

    private static func providerRecord(key: String, raw: [String: Any]) -> AspenSecurityProviderRecord {
        var enriched = raw
        enriched["id"] = raw.stringValue(for: ["id", "key"]) ?? key
        enriched["label"] = raw.stringValue(for: ["label", "title", "name"]) ?? providerLabel(for: key)
        enriched["error"] = raw.stringValue(for: ["error", "lastError"])
        return AspenSecurityProviderRecord.from(enriched, fallbackID: key)
    }

    private static func providerLabel(for key: String) -> String {
        switch key {
        case "guard": return "Aspen Guard"
        case "alexa": return "Alexa"
        case "ring": return "Ring"
        case "dwello": return "Dwello Direct"
        case "dwelloViaAlexa": return "Dwello via Alexa"
        case "kasaTplink": return "Kasa / TP-Link"
        case "tuya": return "Tuya / Smart Life"
        case "homeAssistant": return "Home Assistant"
        case "googleHome": return "Google Home"
        case "hubspace": return "Hubspace"
        default: return AspenSecurityProviderRecord.titleize(key)
        }
    }

    private static func readDictionary(_ url: URL) -> [String: Any]? {
        guard let data = try? Data(contentsOf: url),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return object
    }

    private static func readArray(_ url: URL) -> [[String: Any]] {
        guard let data = try? Data(contentsOf: url),
              let object = try? JSONSerialization.jsonObject(with: data) else {
            return []
        }

        if let array = object as? [[String: Any]] {
            return array
        }

        if let dictionary = object as? [String: Any] {
            for key in ["items", "data", "providers", "devices", "events"] {
                if let array = dictionary[key] as? [[String: Any]] {
                    return array
                }
            }
        }

        return []
    }

    private static func siblingURL(named name: String, near url: URL) -> URL? {
        let candidate = url.deletingLastPathComponent().appendingPathComponent(name)
        return FileManager.default.fileExists(atPath: candidate.path) ? candidate : nil
    }

    private static func newestExistingURL(from urls: [URL]) -> URL? {
        urls
            .filter { FileManager.default.fileExists(atPath: $0.path) }
            .max { modificationDate($0) < modificationDate($1) }
    }

    private static func modificationDate(_ url: URL) -> Date {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let date = attributes[.modificationDate] as? Date else {
            return .distantPast
        }
        return date
    }

    private static var homeIntegrationCandidates: [URL] {
        let roots = rootCandidates
        let relativePaths = [
            "aspen-home-integrations.json",
            "data/config/aspen-home-integrations.json",
            "data/home/aspen-home-integrations.json",
            "data/home-integrations/aspen-home-integrations.json",
            "data/command-workstation/aspen-home-integrations.json",
            "data/aspen-home-integrations.json"
        ]

        return unique(roots.flatMap { root in
            relativePaths.map { root.appendingPathComponent($0) }
        })
    }

    private static var securityAPIDirectoryCandidates: [URL] {
        unique(rootCandidates.map {
            $0
                .appendingPathComponent("data", isDirectory: true)
                .appendingPathComponent("security-api", isDirectory: true)
        })
    }

    private static var rootCandidates: [URL] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        var candidates: [URL] = []

        if let envRoot = ProcessInfo.processInfo.environment["ASPEN_COMMAND_ROOT"], !envRoot.isEmpty {
            candidates.append(URL(fileURLWithPath: envRoot))
        }

        if let appRoot = installedAppRoot {
            candidates.append(appRoot)
        }

        candidates.append(home
            .appendingPathComponent("Documents")
            .appendingPathComponent("04 💻 Code & Projects")
            .appendingPathComponent("AspenCommand")
            .appendingPathComponent("AspenCommandWorkstation"))

        candidates.append(home
            .appendingPathComponent("Documents")
            .appendingPathComponent("AspenCommand")
            .appendingPathComponent("AspenCommandWorkstation"))

        candidates.append(home
            .appendingPathComponent("Documents")
            .appendingPathComponent("Work & Business")
            .appendingPathComponent("SaaS Consulting")
            .appendingPathComponent("aspen-suite"))

        return unique(candidates.map(\.standardizedFileURL))
    }

    private static var installedAppRoot: URL? {
        let fileManager = FileManager.default
        let candidates = [
            fileManager.homeDirectoryForCurrentUser
                .appendingPathComponent("Applications")
                .appendingPathComponent("Aspen Command Center Control.app"),
            URL(fileURLWithPath: "/Applications")
                .appendingPathComponent("Aspen Command Center Control.app")
        ]

        for appURL in candidates where fileManager.fileExists(atPath: appURL.path) {
            guard let environment = Bundle(url: appURL)?
                    .object(forInfoDictionaryKey: "LSEnvironment") as? [String: String],
                  let root = environment["ASPEN_COMMAND_ROOT"],
                  !root.isEmpty else {
                continue
            }
            return URL(fileURLWithPath: root)
        }

        return nil
    }

    private static func unique(_ urls: [URL]) -> [URL] {
        var seen = Set<String>()
        return urls.filter { seen.insert($0.path).inserted }
    }
}
