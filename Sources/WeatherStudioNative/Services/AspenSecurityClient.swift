import Foundation

enum AspenSecurityClientError: LocalizedError {
    case offline
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .offline:
            return "Aspen Security Live Core is not running on 127.0.0.1:4788."
        case .invalidResponse:
            return "Aspen Security Live Core returned an unreadable health response."
        }
    }
}

struct AspenSecurityClient {
    private let baseURL = URL(string: "http://127.0.0.1:4788")!
    private let fileManager = FileManager.default

    var apiURL: String {
        baseURL.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }

    func fetchHealth() async throws -> AspenSecuritySnapshot {
        let url = baseURL.appendingPathComponent("security/health")
        var request = URLRequest(url: url)
        request.timeoutInterval = 1.6
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200..<300).contains(httpResponse.statusCode) else {
                throw AspenSecurityClientError.invalidResponse
            }

            let payload = try JSONDecoder().decode(AspenSecurityHealthPayload.self, from: data)
            return payload.snapshot(defaultAPIURL: apiURL)
        } catch let error as AspenSecurityClientError {
            throw error
        } catch {
            throw AspenSecurityClientError.offline
        }
    }

    func fetchRingIntegration() async -> AspenRingIntegrationSnapshot {
        if let liveSnapshot = await fetchRingIntegrationFromLiveCore() {
            return liveSnapshot
        }

        if let localSnapshot = fetchRingIntegrationFromLocalSnapshot() {
            return localSnapshot
        }

        return .unavailable(message: "Aspen Security Live Core is offline and no local Security API snapshot was found.")
    }

    private func fetchRingIntegrationFromLiveCore() async -> AspenRingIntegrationSnapshot? {
        async let providerPayload = fetchSecurityArray(endpoint: "security/providers")
        async let devicePayload = fetchSecurityArray(endpoint: "security/devices")
        async let cameraPayload = fetchSecurityArray(endpoint: "security/cameras")
        async let eventPayload = fetchSecurityArray(endpoint: "security/events")
        async let alertPayload = fetchSecurityArray(endpoint: "security/alerts")

        let providers = await providerPayload
        let devices = await devicePayload
        let cameras = await cameraPayload
        let events = await eventPayload
        let alerts = await alertPayload

        guard providers != nil || devices != nil || cameras != nil || events != nil || alerts != nil else {
            return nil
        }

        return buildRingSnapshot(
            source: .liveCoreAPI,
            sourcePath: "\(apiURL)/security",
            providers: providers ?? [],
            devices: devices ?? [],
            cameras: cameras ?? [],
            events: events ?? [],
            alerts: alerts ?? [],
            message: "Ring data loaded from Aspen Security Live Core."
        )
    }

    private func fetchSecurityArray(endpoint: String) async -> [[String: Any]]? {
        let url = baseURL.appendingPathComponent(endpoint)
        var request = URLRequest(url: url)
        request.timeoutInterval = 1.6
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200..<300).contains(httpResponse.statusCode) else {
                return nil
            }
            return Self.decodeArray(from: data, preferredKeys: preferredKeys(for: endpoint))
        } catch {
            return nil
        }
    }

    private func fetchRingIntegrationFromLocalSnapshot() -> AspenRingIntegrationSnapshot? {
        guard let root = aspenCommandRoot else { return nil }
        let apiDirectory = root
            .appendingPathComponent("data", isDirectory: true)
            .appendingPathComponent("security-api", isDirectory: true)

        let providers = readSecurityArray(fileName: "providers.json", apiDirectory: apiDirectory)
        let devices = readSecurityArray(fileName: "devices.json", apiDirectory: apiDirectory)
        let cameras = readSecurityArray(fileName: "cameras.json", apiDirectory: apiDirectory)
        let events = readSecurityArray(fileName: "events.json", apiDirectory: apiDirectory)
        let alerts = readSecurityArray(fileName: "alerts.json", apiDirectory: apiDirectory)

        guard providers != nil || devices != nil || cameras != nil || events != nil || alerts != nil else {
            return nil
        }

        return buildRingSnapshot(
            source: .localSnapshot,
            sourcePath: apiDirectory.path,
            providers: providers ?? [],
            devices: devices ?? [],
            cameras: cameras ?? [],
            events: events ?? [],
            alerts: alerts ?? [],
            message: "Ring data loaded from Aspen Command's local Security API snapshot."
        )
    }

    private func readSecurityArray(fileName: String, apiDirectory: URL) -> [[String: Any]]? {
        let url = apiDirectory.appendingPathComponent(fileName)
        guard fileManager.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        return Self.decodeArray(from: data, preferredKeys: preferredKeys(for: fileName))
    }

    private func buildRingSnapshot(
        source: AspenSecuritySurfaceSource,
        sourcePath: String?,
        providers: [[String: Any]],
        devices: [[String: Any]],
        cameras: [[String: Any]],
        events: [[String: Any]],
        alerts: [[String: Any]],
        message: String
    ) -> AspenRingIntegrationSnapshot {
        let providerRecords = providers.enumerated().map {
            AspenSecurityProviderRecord.from($1, fallbackID: "provider-\($0)")
        }
        let ringProvider = providerRecords.first { provider in
            let key = provider.normalizedID
            return key == "ring" || key == "ringalarm" || key.contains("ring")
        }

        var deviceRecords = devices.enumerated().map {
            AspenSecurityDeviceRecord.from($1, fallbackID: "device-\($0)")
        }
        let cameraRecords = cameras.enumerated().map {
            AspenSecurityDeviceRecord.from($1, fallbackID: "camera-\($0)")
        }

        let deviceIDs = Set(deviceRecords.map(\.id))
        deviceRecords.append(contentsOf: cameraRecords.filter { !deviceIDs.contains($0.id) && $0.isRing })

        return AspenRingIntegrationSnapshot(
            source: source,
            provider: ringProvider,
            devices: deviceRecords.filter(\.isRing),
            cameras: cameraRecords.filter(\.isRing),
            events: events.enumerated().map { AspenSecurityEventRecord.from($1, fallbackID: "event-\($0)") }.filter(\.isRing),
            alerts: alerts.enumerated().map { AspenSecurityAlertRecord.from($1, fallbackID: "alert-\($0)") }.filter(\.isRing),
            checkedAt: Date(),
            sourcePath: sourcePath,
            message: message
        )
    }

    private func preferredKeys(for endpointOrFile: String) -> [String] {
        if endpointOrFile.contains("provider") { return ["providers", "items", "data"] }
        if endpointOrFile.contains("device") { return ["devices", "items", "data"] }
        if endpointOrFile.contains("camera") { return ["cameras", "items", "data"] }
        if endpointOrFile.contains("event") { return ["events", "items", "data"] }
        if endpointOrFile.contains("alert") { return ["alerts", "items", "data"] }
        return ["items", "data"]
    }

    private var aspenCommandRoot: URL? {
        aspenCommandRootCandidates.first { fileManager.fileExists(atPath: $0.path) }
    }

    private var aspenCommandRootCandidates: [URL] {
        let home = fileManager.homeDirectoryForCurrentUser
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

        var seen = Set<String>()
        return candidates
            .map(\.standardizedFileURL)
            .filter { seen.insert($0.path).inserted }
    }

    private var installedAppRoot: URL? {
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

    private static func decodeArray(from data: Data, preferredKeys: [String]) -> [[String: Any]]? {
        guard let object = try? JSONSerialization.jsonObject(with: data) else { return nil }

        if let array = object as? [[String: Any]] {
            return array
        }

        guard let dictionary = object as? [String: Any] else { return nil }

        for key in preferredKeys {
            if let array = dictionary[key] as? [[String: Any]] {
                return array
            }
        }

        if let nested = dictionary["security"] as? [String: Any] {
            for key in preferredKeys {
                if let array = nested[key] as? [[String: Any]] {
                    return array
                }
            }
        }

        return nil
    }
}
