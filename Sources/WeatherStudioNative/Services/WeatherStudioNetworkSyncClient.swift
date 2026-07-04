import Foundation
#if canImport(AppKit)
import AppKit
#endif

struct WeatherStudioNetworkSyncClient {
    private let fileManager = FileManager.default

    func fetchSnapshot() async -> WeatherStudioNetworkSyncSnapshot {
        guard let url = existingContractURL,
              let data = try? Data(contentsOf: url) else {
            if let fallback = optimizationBridgeFallback {
                return fallback.weatherStudioSyncSnapshot()
            }
            return .notPublished(contractPath: preferredContractURL?.path)
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        do {
            return try decoder.decode(WeatherStudioNetworkSyncSnapshot.self, from: data)
        } catch {
            if let fallback = optimizationBridgeFallback {
                return fallback.weatherStudioSyncSnapshot()
            }
            return .notPublished(contractPath: url.path)
        }
    }

    func openContractFile() {
        #if canImport(AppKit)
        guard let url = openableSyncURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
        #endif
    }

    private var existingContractURL: URL? {
        contractURLCandidates.first { fileManager.fileExists(atPath: $0.path) }
    }

    private var openableSyncURL: URL? {
        existingContractURL
            ?? optimizationBridgeURLCandidates.first { fileManager.fileExists(atPath: $0.path) }
    }

    private var preferredContractURL: URL? {
        contractURLCandidates.first
    }

    private var optimizationBridgeFallback: WeatherStudioNetworkOptimizationBridgeSnapshot? {
        guard let url = optimizationBridgeURLCandidates.first(where: { fileManager.fileExists(atPath: $0.path) }),
              let data = try? Data(contentsOf: url) else {
            return nil
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(WeatherStudioNetworkOptimizationBridgeSnapshot.self, from: data)
    }

    private var contractURLCandidates: [URL] {
        unique(rootCandidates.map {
            $0
                .appendingPathComponent("data", isDirectory: true)
                .appendingPathComponent("network", isDirectory: true)
                .appendingPathComponent("network-security-optimization-sync.json")
        })
    }

    private var optimizationBridgeURLCandidates: [URL] {
        unique(rootCandidates.map {
            $0
                .appendingPathComponent("data", isDirectory: true)
                .appendingPathComponent("network", isDirectory: true)
                .appendingPathComponent("network-optimization-bridge.json")
        })
    }

    private var rootCandidates: [URL] {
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

        return unique(candidates.map(\.standardizedFileURL))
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

    private func unique(_ urls: [URL]) -> [URL] {
        var seen = Set<String>()
        return urls.filter { seen.insert($0.path).inserted }
    }
}
