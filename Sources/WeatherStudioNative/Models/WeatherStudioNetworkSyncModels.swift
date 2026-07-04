import Foundation

struct WeatherStudioNetworkSyncSnapshot: Codable, Equatable, Identifiable {
    var id: String { "weather-studio-network-sync" }
    let schemaVersion: Int
    let generatedAt: Date
    let context: String
    let ownerWorkspace: String
    let consumerWorkspaces: [String]
    let bridgeMode: String
    let boundary: String
    let routeID: String
    let contractPath: String
    let securityPosture: String
    let securityScore: Int
    let securitySummary: String
    let optimizationPosture: String
    let optimizationScore: Int
    let optimizationSummary: String
    let securitySignals: [WeatherStudioNetworkSecuritySignal]
    let optimizationSignals: [WeatherStudioNetworkOptimizationSignal]
    let missingTools: [WeatherStudioNetworkToolGap]
    let destinations: [WeatherStudioNetworkDestination]

    static let empty = notPublished()

    static func notPublished(contractPath: String? = nil) -> WeatherStudioNetworkSyncSnapshot {
        WeatherStudioNetworkSyncSnapshot(
            schemaVersion: 1,
            generatedAt: Date(timeIntervalSince1970: 0),
            context: "not published",
            ownerWorkspace: "Network Evidence Store",
            consumerWorkspaces: ["Aspen Security", "iMac Optimization", "Aspen Home Command Center"],
            bridgeMode: "Read-only shared sync",
            boundary: "Aspen Command has not published the shared Network, Security, and Optimization sync file yet.",
            routeID: "network-workspace-main",
            contractPath: contractPath ?? "data/network/network-security-optimization-sync.json",
            securityPosture: "No Signal",
            securityScore: 0,
            securitySummary: "Aspen Home Command Center is waiting for Aspen Command Network to publish security evidence.",
            optimizationPosture: "No Signal",
            optimizationScore: 0,
            optimizationSummary: "Aspen Home Command Center is waiting for Aspen Command Network to publish optimization evidence.",
            securitySignals: [],
            optimizationSignals: [],
            missingTools: WeatherStudioNetworkToolGap.defaultGaps,
            destinations: WeatherStudioNetworkDestination.defaultDestinations
        )
    }

    var hasEvidence: Bool {
        generatedAt.timeIntervalSince1970 > 0
    }
}

struct WeatherStudioNetworkSecuritySignal: Codable, Equatable, Identifiable {
    let id: String
    let title: String
    let status: String
    let detail: String
    let securityImpact: String
    let routeID: String
}

struct WeatherStudioNetworkOptimizationSignal: Codable, Equatable, Identifiable {
    let id: String
    let title: String
    let status: String
    let detail: String
    let optimizationImpact: String
    let routeID: String
}

struct WeatherStudioNetworkToolGap: Codable, Equatable, Identifiable {
    let id: String
    let title: String
    let status: String
    let detail: String

    static let defaultGaps: [WeatherStudioNetworkToolGap] = [
        .init(
            id: "router-connector",
            title: "Router / AT&T Connector",
            status: "Missing",
            detail: "Needed for real pause, block, profile, gateway, and router rule control. Until then Weather Studio keeps AT&T and router actions read-only."
        ),
        .init(
            id: "latency-dns-probe",
            title: "Latency + DNS Probe",
            status: "Needed",
            detail: "Needed before Aspen Home Command Center can separate weather, outage, gateway, DNS, and Mac performance causes."
        ),
        .init(
            id: "wifi-quality-history",
            title: "Wi-Fi Quality History",
            status: "Needed",
            detail: "Needed before weak-room, signal, and device reliability claims can be trended over time."
        ),
        .init(
            id: "notification-policy",
            title: "Notification Policy",
            status: "Needed",
            detail: "Needed before new joins, provider issues, VPN gaps, and DNS failures become user-approved alerts."
        )
    ]
}

struct WeatherStudioNetworkDestination: Codable, Equatable, Identifiable {
    let id: String
    let title: String
    let status: String
    let detail: String
    let routeID: String

    static let defaultDestinations: [WeatherStudioNetworkDestination] = [
        .init(
            id: "aspen-security",
            title: "Aspen Security",
            status: "Consumer",
            detail: "Reads network threat, device, provider, VPN, Bluetooth, Z-Wave, and AT&T evidence without owning router control.",
            routeID: "home-security"
        ),
        .init(
            id: "imac-optimization",
            title: "iMac Optimization",
            status: "Consumer",
            detail: "Reads the same network score before blaming the Mac for speed, DNS, provider, VPN, or gateway issues.",
            routeID: "imacos-dashboard"
        ),
        .init(
            id: "aspen-weather-studio",
            title: "Aspen Home Command Center",
            status: "Consumer",
            detail: "Combines weather, provider health, Ring, Security, and Network evidence in one command view.",
            routeID: "weather-security"
        )
    ]
}

struct WeatherStudioNetworkOptimizationBridgeSnapshot: Codable, Equatable {
    let schemaVersion: Int
    let generatedAt: Date
    let ownerWorkspace: String
    let consumerWorkspace: String
    let bridgeMode: String
    let boundary: String
    let posture: String
    let score: Int
    let summary: String
    let routeID: String
    let contractPath: String
    let signals: [WeatherStudioNetworkOptimizationSignal]
    let missingTools: [WeatherStudioNetworkToolGap]

    func weatherStudioSyncSnapshot() -> WeatherStudioNetworkSyncSnapshot {
        let boundedScore = max(0, min(100, score))
        let postureLabel: String

        switch boundedScore {
        case 70...100:
            postureLabel = "Partial Network Clear"
        case 45..<70:
            postureLabel = "Partial Network Watch"
        default:
            postureLabel = "Partial Network Review"
        }

        return WeatherStudioNetworkSyncSnapshot(
            schemaVersion: schemaVersion,
            generatedAt: generatedAt,
            context: "Optimization bridge fallback",
            ownerWorkspace: ownerWorkspace,
            consumerWorkspaces: [consumerWorkspace, "Aspen Home Command Center"],
            bridgeMode: bridgeMode,
            boundary: "\(boundary) Aspen Home Command Center is reading this older optimization bridge because the newer shared Security + Optimization sync file has not been published yet.",
            routeID: routeID,
            contractPath: contractPath,
            securityPosture: postureLabel,
            securityScore: boundedScore,
            securitySummary: "Aspen Home Command Center found real Network evidence through the optimization bridge. Publish the newer shared sync to add the full Security, Bluetooth, Z-Wave, VPN, AT&T, provider, and threat contract.",
            optimizationPosture: posture,
            optimizationScore: boundedScore,
            optimizationSummary: summary,
            securitySignals: signals.map(WeatherStudioNetworkSecuritySignal.fromOptimizationSignal),
            optimizationSignals: signals,
            missingTools: missingTools,
            destinations: WeatherStudioNetworkDestination.defaultDestinations
        )
    }
}

extension WeatherStudioNetworkSecuritySignal {
    static func fromOptimizationSignal(_ signal: WeatherStudioNetworkOptimizationSignal) -> WeatherStudioNetworkSecuritySignal {
        let mapped: (id: String, title: String, impact: String)

        switch signal.id {
        case "gateway":
            mapped = (
                id: "gateway-att",
                title: "Gateway / AT&T Evidence",
                impact: signal.status.lowercased().contains("review")
                    ? "Security cannot claim router control until gateway evidence is proven."
                    : "Gateway context is visible for Security and Aspen Home Command Center."
            )
        case "dns":
            mapped = (
                id: "dns-evidence",
                title: "DNS Evidence",
                impact: "DNS issues can explain app, camera, smart-home, and provider delays before blaming devices."
            )
        case "device-load":
            mapped = (
                id: "device-intake",
                title: "Device Intake",
                impact: "Device load and review state can feed room, trust, watch, and setup views."
            )
        case "vpn":
            mapped = (
                id: "vpn-route",
                title: "VPN / Privacy Route",
                impact: "Security should not assume VPN protection unless the route is confirmed."
            )
        case "providers":
            mapped = (
                id: "provider-health",
                title: "Provider Health",
                impact: "Provider issues may explain smart-home, Ring, Alexa, or app failures."
            )
        case "threats":
            mapped = (
                id: "network-threats",
                title: "Network Threat Posture",
                impact: "Threat posture should be scanned before trusted smart-home control expands."
            )
        default:
            mapped = (
                id: signal.id,
                title: signal.title,
                impact: signal.optimizationImpact
            )
        }

        return WeatherStudioNetworkSecuritySignal(
            id: mapped.id,
            title: mapped.title,
            status: signal.status,
            detail: signal.detail,
            securityImpact: mapped.impact,
            routeID: signal.routeID
        )
    }
}
