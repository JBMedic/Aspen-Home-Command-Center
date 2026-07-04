import SwiftUI

enum CommandWorkspacePage: String, CaseIterable, Identifiable {
    case dashboard
    case readiness
    case alerts
    case integrations

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard: "Dashboard"
        case .readiness: "Readiness"
        case .alerts: "Alerts"
        case .integrations: "Integrations"
        }
    }

    var detail: String {
        switch self {
        case .dashboard: "home snapshot"
        case .readiness: "home status"
        case .alerts: "weather warnings"
        case .integrations: "connected systems"
        }
    }

    var symbolName: String {
        switch self {
        case .dashboard: "square.grid.2x2.fill"
        case .readiness: "gauge.medium"
        case .alerts: "bell.badge.fill"
        case .integrations: "link.badge.plus"
        }
    }
}

struct CommandWorkspaceView: View {
    @EnvironmentObject private var store: WeatherStore
    var forecast: ForecastResponse
    var selectedPage: CommandWorkspacePage

    private var severeAlerts: [WeatherAlertFeature] {
        store.weatherAlerts.filter(\.properties.isSevereRelevant)
    }

    private var emergencyAlerts: [WeatherAlertFeature] {
        store.weatherAlerts.filter(\.properties.shouldPopEmergencyWarning)
    }

    private var rainChance: Double {
        forecast.hourlyEntries(limit: 8).map(\.precipitationProbability).max() ?? 0
    }

    private var today: DailyForecastEntry? {
        forecast.dailyEntries().first
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                pageHeader
                pageContent
            }
            .frame(maxWidth: 1060, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .top)
            .padding(18)
        }
    }

    private var pageHeader: some View {
        HStack(spacing: 14) {
            Image(systemName: selectedPage.symbolName)
                .font(.title2.weight(.semibold))
                .foregroundStyle(pageTint)
                .frame(width: 44, height: 44)
                .background(pageTint.opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(pageTitle)
                    .font(.largeTitle.weight(.heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(pageSubtitle)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
    }

    @ViewBuilder
    private var pageContent: some View {
        switch selectedPage {
        case .dashboard:
            dashboardContent
        case .readiness:
            readinessContent
        case .alerts:
            alertsContent
        case .integrations:
            integrationsContent
        }
    }

    private var dashboardContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            OverviewDashboardView(forecast: forecast)

            CommandOverviewRow(
                title: "Right Now",
                status: "\(WeatherFormatters.rounded(forecast.current.temperature))\(store.unit.symbol)",
                detail: "\(forecast.currentCondition.title) · feels \(WeatherFormatters.rounded(forecast.current.apparentTemperature))\(store.unit.symbol) · rain \(WeatherFormatters.rounded(rainChance))%",
                symbolName: forecast.currentCondition.symbolName,
                tint: weatherTint
            )

            CommandOverviewRow(
                title: "Sun Timing",
                status: today.map { WeatherFormatters.compactTimeLabel(fromDateTime: $0.sunset) } ?? "--",
                detail: sunDetail,
                symbolName: "sunset.fill",
                tint: .yellow
            )

            CommandOverviewRow(
                title: "Home Watch",
                status: store.homeAutomationSnapshot.readinessLabel,
                detail: "\(store.homeAutomationSnapshot.onlineDeviceCount)/\(store.homeAutomationSnapshot.devices.count) devices online · \(store.homeAutomationSnapshot.lowBatteryCount) low battery",
                symbolName: "house.and.flag.fill",
                tint: store.homeAutomationSnapshot.source == .unavailable ? .orange : .green
            )
        }
    }

    private var readinessContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            CommandOverviewRow(
                title: "Weather Readiness",
                status: weatherReadinessLabel,
                detail: "\(forecast.currentCondition.title) · feels \(WeatherFormatters.rounded(forecast.current.apparentTemperature))\(store.unit.symbol)",
                symbolName: forecast.currentCondition.symbolName,
                tint: weatherTint
            )

            CommandOverviewRow(
                title: "Home Automation",
                status: store.homeAutomationSnapshot.readinessLabel,
                detail: "\(store.homeAutomationSnapshot.devices.count) devices · \(store.homeAutomationSnapshot.routines.count) routines",
                symbolName: "house.and.flag.fill",
                tint: store.homeAutomationSnapshot.source == .unavailable ? .orange : .green
            )

            CommandOverviewRow(
                title: "Security + Ring",
                status: store.aspenRingSnapshot.readinessLabel,
                detail: "\(store.aspenRingSnapshot.ringCameras.count) cameras · \(store.aspenRingSnapshot.ringAlerts.count) alerts",
                symbolName: "lock.shield.fill",
                tint: store.aspenRingSnapshot.provider?.needsAuth == true ? .orange : .blue
            )

            CommandOverviewRow(
                title: "Network Sync",
                status: store.aspenNetworkSyncSnapshot.hasEvidence ? "Linked" : "Waiting",
                detail: store.aspenNetworkSyncSnapshot.securitySummary,
                symbolName: "network",
                tint: store.aspenNetworkSyncSnapshot.hasEvidence ? .green : .secondary
            )
        }
    }

    @ViewBuilder
    private var alertsContent: some View {
        if severeAlerts.isEmpty {
            CommandOverviewRow(
                title: "Weather Warnings",
                status: "Clear",
                detail: store.alertStatusText,
                symbolName: "checkmark.shield.fill",
                tint: .green
            )
        } else {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(severeAlerts.prefix(6)) { alert in
                    CommandAlertRow(alert: alert)
                }
            }
        }
    }

    private var integrationsContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            CommandOverviewRow(
                title: "Aspen Security",
                status: store.aspenSecuritySnapshot.status,
                detail: store.aspenSecuritySnapshot.nextAction,
                symbolName: "lock.shield.fill",
                tint: store.aspenSecuritySnapshot.isLive ? .green : .orange
            )

            CommandOverviewRow(
                title: "Ring Bridge",
                status: store.aspenRingSnapshot.readinessLabel,
                detail: store.aspenRingSnapshot.message,
                symbolName: "video.doorbell.fill",
                tint: store.aspenRingSnapshot.provider?.needsAuth == true ? .orange : .blue
            )

            CommandOverviewRow(
                title: "Home Automation",
                status: store.homeAutomationSnapshot.readinessLabel,
                detail: store.homeAutomationSnapshot.readinessDetail,
                symbolName: "house.and.flag.fill",
                tint: store.homeAutomationSnapshot.source == .unavailable ? .orange : .green
            )

            CommandOverviewRow(
                title: "Network Evidence",
                status: store.aspenNetworkSyncSnapshot.securityPosture,
                detail: store.aspenNetworkSyncSnapshot.boundary,
                symbolName: "network",
                tint: store.aspenNetworkSyncSnapshot.hasEvidence ? .green : .secondary
            )
        }
    }

    private var pageTitle: String {
        switch selectedPage {
        case .dashboard: "Today Overview"
        case .readiness: "Home Readiness"
        case .alerts: "Weather Alerts"
        case .integrations: "Integrations"
        }
    }

    private var pageSubtitle: String {
        switch selectedPage {
        case .dashboard:
            return "\(store.selectedPlace.displayName) · \(forecast.currentCondition.title), rain \(WeatherFormatters.rounded(rainChance))%"
        case .readiness:
            return "\(store.selectedPlace.displayName) home command status"
        case .alerts:
            return store.alertStatusText
        case .integrations:
            return "Live bridges and local connection boundaries"
        }
    }

    private var pageTint: Color {
        switch selectedPage {
        case .dashboard, .readiness:
            return weatherTint
        case .alerts:
            return emergencyAlerts.isEmpty ? .green : .red
        case .integrations:
            return .teal
        }
    }

    private var weatherReadinessLabel: String {
        if !emergencyAlerts.isEmpty { return "Emergency" }
        if !severeAlerts.isEmpty { return "Watch" }
        return "Ready"
    }

    private var weatherTint: Color {
        if !emergencyAlerts.isEmpty { return .red }
        if !severeAlerts.isEmpty { return .orange }
        return forecast.currentCondition.theme.accentColor
    }

    private var sunDetail: String {
        guard let today else { return "Sun timing unavailable" }
        let sunrise = WeatherFormatters.compactTimeLabel(fromDateTime: today.sunrise)
        let sunset = WeatherFormatters.compactTimeLabel(fromDateTime: today.sunset)
        return "Sunrise \(sunrise) · sunset \(sunset)"
    }
}

private struct CommandOverviewRow: View {
    var title: String
    var status: String
    var detail: String
    var symbolName: String
    var tint: Color

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbolName)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 38, height: 38)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title)
                        .font(.headline.weight(.heavy))
                        .lineLimit(1)

                    Text(status)
                        .font(.caption.weight(.heavy))
                        .lineLimit(1)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(tint.opacity(0.14), in: Capsule())
                        .foregroundStyle(tint)
                }

                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct CommandAlertRow: View {
    var alert: WeatherAlertFeature

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: alert.properties.isTornadoRelevant ? "tornado" : "exclamationmark.triangle.fill")
                .font(.title3.weight(.semibold))
                .foregroundStyle(alert.properties.shouldPopEmergencyWarning ? .red : .orange)
                .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 5) {
                Text(alert.properties.headline ?? alert.properties.event)
                    .font(.headline.weight(.bold))
                    .lineLimit(2)

                Text("\(alert.properties.issuedTimeLabel) · expires \(alert.properties.expiresTimeLabel)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Text(alert.properties.instruction ?? alert.properties.description ?? "Review official local guidance.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
        }
        .padding(14)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
