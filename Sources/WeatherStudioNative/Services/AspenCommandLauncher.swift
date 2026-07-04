import AppKit
import Foundation

struct AspenCommandLauncher {
    private let fileManager = FileManager.default

    func openSecurityWorkspace(
        place: WeatherPlace,
        forecast: ForecastResponse?,
        unit: TemperatureUnit,
        securitySnapshot: AspenSecuritySnapshot,
        severeAlertCount: Int
    ) async -> AspenCommandLaunchResult {
        guard let appURL = installedAppURL else {
            return AspenCommandLaunchResult(
                status: .appMissing,
                title: "Aspen Command not found",
                detail: "Install or rebuild Aspen Command Center Control, then try again.",
                appPath: nil,
                handoffPath: nil,
                checkedAt: Date()
            )
        }

        let handoffURL = writeSecurityHandoff(
            place: place,
            forecast: forecast,
            unit: unit,
            securitySnapshot: securitySnapshot,
            severeAlertCount: severeAlertCount
        )

        do {
            try await openApp(at: appURL)
            return AspenCommandLaunchResult(
                status: .launched,
                title: "Aspen Security opened",
                detail: handoffURL == nil
                    ? "Aspen Command launched. No app-bridge inbox was available for a route request."
                    : "Aspen Command launched with an Aspen Home Command Center security handoff.",
                appPath: appURL.path,
                handoffPath: handoffURL?.path,
                checkedAt: Date()
            )
        } catch {
            return AspenCommandLaunchResult(
                status: .failed,
                title: "Could not open Aspen Command",
                detail: error.localizedDescription,
                appPath: appURL.path,
                handoffPath: handoffURL?.path,
                checkedAt: Date()
            )
        }
    }

    private var installedAppURL: URL? {
        appCandidates.first { fileManager.fileExists(atPath: $0.path) }
    }

    private var appCandidates: [URL] {
        [
            fileManager.homeDirectoryForCurrentUser
                .appendingPathComponent("Applications")
                .appendingPathComponent("Aspen Command Center Control.app"),
            URL(fileURLWithPath: "/Applications")
                .appendingPathComponent("Aspen Command Center Control.app")
        ]
    }

    private var bridgeInboxURL: URL? {
        let directRoot = fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Documents")
            .appendingPathComponent("AspenCommand")
            .appendingPathComponent("AspenCommandWorkstation")
            .appendingPathComponent("data")
            .appendingPathComponent("app-bridge")
            .appendingPathComponent("inbox")

        if fileManager.fileExists(atPath: directRoot.path) {
            return directRoot
        }

        guard let appURL = installedAppURL,
              let rootPath = Bundle(url: appURL)?
                .object(forInfoDictionaryKey: "LSEnvironment") as? [String: String] else {
            return nil
        }

        guard let commandRoot = rootPath["ASPEN_COMMAND_ROOT"] else {
            return nil
        }

        let plistRoot = URL(fileURLWithPath: commandRoot)
            .appendingPathComponent("data")
            .appendingPathComponent("app-bridge")
            .appendingPathComponent("inbox")

        return fileManager.fileExists(atPath: plistRoot.path) ? plistRoot : nil
    }

    private func writeSecurityHandoff(
        place: WeatherPlace,
        forecast: ForecastResponse?,
        unit: TemperatureUnit,
        securitySnapshot: AspenSecuritySnapshot,
        severeAlertCount: Int
    ) -> URL? {
        guard let bridgeInboxURL else { return nil }

        let request = AspenCommandSecurityHandoff(
            id: UUID().uuidString,
            sourceApp: "weather-studio",
            targetApp: "aspen-command",
            route: "home-security",
            workspace: "Aspen Security · Ring",
            action: "open-ring-security-integration",
            targetProvider: "ring",
            createdAt: ISO8601DateFormatter().string(from: Date()),
            weatherContext: AspenCommandSecurityHandoff.WeatherContext(
                placeName: place.displayName,
                placeSubtitle: place.subtitle,
                condition: forecast?.currentCondition.title ?? "Weather syncing",
                feelsLike: forecast.map { "\(WeatherFormatters.rounded($0.current.apparentTemperature))\(unit.symbol)" } ?? "--",
                severeAlertCount: severeAlertCount,
                aspenSecurityAPI: securitySnapshot.apiURL
            )
        )

        let fileURL = bridgeInboxURL
            .appendingPathComponent("weather-studio-open-aspen-security-\(request.id).json")

        do {
            let data = try JSONEncoder.prettySorted.encode(request)
            try data.write(to: fileURL, options: [.atomic])
            return fileURL
        } catch {
            return nil
        }
    }

    private func openApp(at url: URL) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true

            NSWorkspace.shared.openApplication(at: url, configuration: configuration) { _, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }
}

private extension JSONEncoder {
    static var prettySorted: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}
