import SwiftUI

enum WeatherWorkspaceSection: String, CaseIterable, Identifiable {
    case workspaces = "Overview"
    case overview = "Weather"
    case radar = "Radar"
    case cities = "Cities"
    case clock = "Clock"
    case planner = "Planner"
    case security = "Security"
    case homeAutomation = "Home"
    case climate = "Climate"
    case profile = "Profile"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .workspaces: "square.grid.2x2.fill"
        case .overview: "sparkles.rectangle.stack"
        case .radar: "dot.radiowaves.left.and.right"
        case .cities: "building.2.crop.circle"
        case .clock: "clock.badge"
        case .planner: "calendar.badge.clock"
        case .security: "lock.shield.fill"
        case .homeAutomation: "house.and.flag.fill"
        case .climate: "globe.americas.fill"
        case .profile: "person.crop.circle"
        }
    }

    var workspaceRoot: WeatherWorkspaceSection {
        switch self {
        case .radar, .cities, .climate:
            return .overview
        case .clock:
            return .planner
        default:
            return self
        }
    }
}

struct WeatherDetailView: View {
    @EnvironmentObject private var store: WeatherStore
    @Binding var selectedSection: WeatherWorkspaceSection
    @State private var selectedCommandPage: CommandWorkspacePage = .dashboard
    @State private var selectedProductivityPanel: ProductivityPanel = .briefing
    @State private var selectedHomeCategory: AspenHomeAutomationCategory = .overview
    @State private var selectedSecurityPanel: AspenSecurityPanel = .overview

    var body: some View {
        Group {
            if let forecast = store.forecast {
                VStack(spacing: 0) {
                    WorkspaceSectionHeader(selectedSection: $selectedSection)

                    Divider()

                    HStack(spacing: 0) {
                        sectionContent(forecast: forecast)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        Divider()

                        WorkspaceSectionsPanel(
                            forecast: forecast,
                            selectedSection: $selectedSection,
                            selectedCommandPage: $selectedCommandPage,
                            selectedProductivityPanel: $selectedProductivityPanel,
                            selectedHomeCategory: $selectedHomeCategory,
                            selectedSecurityPanel: $selectedSecurityPanel
                        )
                        .frame(width: 324)
                    }
                }
                .background(DetailBackground(condition: forecast.currentCondition, appTheme: store.appTheme))
            } else {
                LoadingForecastView()
            }
        }
    }

    @ViewBuilder
    private func sectionContent(forecast: ForecastResponse) -> some View {
        switch selectedSection {
        case .workspaces:
            CommandWorkspaceView(
                forecast: forecast,
                selectedPage: selectedCommandPage
            )
        case .overview:
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    OverviewDashboardView(forecast: forecast)
                    CurrentWeatherView(place: store.selectedPlace, forecast: forecast, unit: store.unit, appTheme: store.appTheme)
                    WeatherVitalsView(forecast: forecast, unit: store.unit, appTheme: store.appTheme)
                    WeatherEventTimelineView(
                        forecast: forecast,
                        unit: store.unit,
                        appTheme: store.appTheme,
                        alerts: store.weatherAlerts,
                        alertStatusText: store.alertStatusText,
                        isLoadingAlerts: store.isLoadingAlerts
                    )

                    ForecastPairView(forecast: forecast, unit: store.unit)
                }
                .frame(maxWidth: 1180, alignment: .topLeading)
                .frame(maxWidth: .infinity, alignment: .top)
                .padding(18)
            }
        case .radar:
            RadarWeatherView()
        case .cities:
            CitiesBoardView()
        case .clock:
            ClockWorkspaceView()
        case .planner:
            ProductivityWorkspaceView(forecast: forecast, selectedPanel: $selectedProductivityPanel)
        case .security:
            AspenSecurityWorkspaceView(forecast: forecast, selectedPanel: $selectedSecurityPanel)
        case .homeAutomation:
            AspenHomeAutomationWorkspaceView(selectedCategory: $selectedHomeCategory, forecast: forecast)
        case .climate:
            ClimateProjectionView()
        case .profile:
            ProfileView()
        }
    }
}

private struct WorkspaceSectionHeader: View {
    @EnvironmentObject private var store: WeatherStore
    @Binding var selectedSection: WeatherWorkspaceSection

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: selectedSection.symbolName)
                .font(.headline.weight(.heavy))
                .foregroundStyle(headerTint)
                .frame(width: 34, height: 34)
                .background(headerTint.opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(headerTitle)
                    .font(.headline.weight(.heavy))
                    .lineLimit(1)

                Text(headerDetail)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            if store.isLoadingWorld || store.isLoadingClimate || store.isLoadingRadar || store.isLoadingAspenSecurity || store.isLoadingHomeAutomation || store.isLoadingAspenNetworkSync {
                ProgressView()
                    .controlSize(.small)
            }

            HeaderStatusChip(title: headerStatus, symbolName: headerStatusSymbol, tint: headerTint)

            Text(store.statusText.isEmpty ? store.selectedPlace.displayName : store.statusText)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .background(.bar)
    }

    private var headerTitle: String {
        switch selectedSection {
        case .workspaces: "Command Overview"
        case .overview: "Weather"
        case .radar: "Radar"
        case .cities: "Cities + Regions"
        case .clock: "Clock + Alarms"
        case .planner: "Planner"
        case .security: "Security"
        case .homeAutomation: "Home Automation"
        case .climate: "Climate"
        case .profile: "Profile"
        }
    }

    private var headerDetail: String {
        switch selectedSection.workspaceRoot {
        case .workspaces: "Home status, weather risk, alerts, and connected systems"
        case .overview: "Forecast, radar, saved cities, regions, and climate"
        case .planner: "Calendar, email, tasks, clocks, and weather alarms"
        case .homeAutomation: "Providers, devices, routines, locks, and local bridge status"
        case .security: "Aspen Security, Ring, network evidence, and weather guard"
        case .profile: "Name, preferences, mode, units, and alert settings"
        default: "Workspace"
        }
    }

    private var headerStatus: String {
        let severe = store.weatherAlerts.filter(\.properties.isSevereRelevant).count
        if severe > 0 { return "\(severe) alerts" }
        if store.forecast == nil { return "Loading" }
        return "Ready"
    }

    private var headerStatusSymbol: String {
        headerStatus == "Ready" ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
    }

    private var headerTint: Color {
        let severe = store.weatherAlerts.filter(\.properties.isSevereRelevant).count
        if severe > 0 { return .orange }
        return store.appTheme.accentColor
    }
}

private struct HeaderStatusChip: View {
    var title: String
    var symbolName: String
    var tint: Color

    var body: some View {
        Label(title, systemImage: symbolName)
            .font(.caption.weight(.heavy))
            .lineLimit(1)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(tint.opacity(0.14), in: Capsule())
            .foregroundStyle(tint)
    }
}

private struct WorkspaceSectionsPanel: View {
    @EnvironmentObject private var store: WeatherStore
    var forecast: ForecastResponse
    @Binding var selectedSection: WeatherWorkspaceSection
    @Binding var selectedCommandPage: CommandWorkspacePage
    @Binding var selectedProductivityPanel: ProductivityPanel
    @Binding var selectedHomeCategory: AspenHomeAutomationCategory
    @Binding var selectedSecurityPanel: AspenSecurityPanel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                inspectorHeader

                switch selectedSection.workspaceRoot {
                case .workspaces:
                    commandSections
                case .overview:
                    weatherSections
                case .planner:
                    plannerSections
                case .homeAutomation:
                    homeSections
                case .security:
                    securitySections
                case .profile:
                    profileSections
                default:
                    EmptyView()
                }
            }
            .padding(14)
        }
        .background(inspectorBackground)
    }

    private var inspectorHeader: some View {
        HStack(spacing: 8) {
            Image(systemName: "sidebar.right")
                .font(.caption.weight(.heavy))
                .foregroundStyle(workspaceContext.tint)

            Text("PAGES")
                .font(.caption.weight(.heavy))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            Spacer(minLength: 0)

            Text(workspaceContext.status)
                .font(.caption2.weight(.heavy))
                .foregroundStyle(workspaceContext.tint)
                .lineLimit(1)
        }
    }

    private var commandSections: some View {
        VStack(alignment: .leading, spacing: 12) {
            WorkspacePanelSection(title: "Overview Pages", symbolName: "rectangle.stack.fill") {
                ForEach(CommandWorkspacePage.allCases) { page in
                    WorkspacePanelButton(
                        title: page.title,
                        detail: page.detail,
                        symbolName: page.symbolName,
                        isSelected: selectedSection == .workspaces && selectedCommandPage == page
                    ) {
                        selectedSection = .workspaces
                        selectedCommandPage = page
                    }
                }
            }

            WorkspacePanelSection(title: "System Signals", symbolName: "waveform.path.ecg") {
                WorkspaceSignalRow(title: "Weather alerts", value: severeAlertCount == 0 ? "Clear" : "\(severeAlertCount)", tint: severeAlertCount == 0 ? .green : .red)
                WorkspaceSignalRow(title: "Security bridge", value: store.aspenRingSnapshot.readinessLabel, tint: store.aspenRingSnapshot.provider?.needsAuth == true ? .orange : .blue)
                WorkspaceSignalRow(title: "Network sync", value: store.aspenNetworkSyncSnapshot.hasEvidence ? "Linked" : "Waiting", tint: store.aspenNetworkSyncSnapshot.hasEvidence ? .green : .orange)
            }
        }
    }

    private var weatherSections: some View {
        VStack(alignment: .leading, spacing: 12) {
            WorkspacePanelSection(title: "Weather Pages", symbolName: "cloud.sun.fill") {
                WorkspacePanelButton(title: "Overview", detail: "dashboard", symbolName: "sparkles.rectangle.stack", isSelected: selectedSection == .overview) {
                    selectedSection = .overview
                }
                WorkspacePanelButton(title: "Radar", detail: "storm motion", symbolName: "dot.radiowaves.left.and.right", isSelected: selectedSection == .radar) {
                    selectedSection = .radar
                }
                WorkspacePanelButton(title: "Cities", detail: "regions and time zones", symbolName: "building.2.crop.circle", isSelected: selectedSection == .cities) {
                    selectedSection = .cities
                }
                WorkspacePanelButton(title: "Climate", detail: "long-range view", symbolName: "globe.americas.fill", isSelected: selectedSection == .climate) {
                    selectedSection = .climate
                }
            }

            WorkspacePanelSection(title: "Saved Places", symbolName: "mappin.and.ellipse") {
                ForEach(store.displayedSavedPlaces.prefix(8)) { place in
                    Button {
                        Task { await store.load(place: place) }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: store.selectedPlace.id == place.id ? "mappin.circle.fill" : "mappin.circle")
                                .foregroundStyle(store.selectedPlace.id == place.id ? store.appTheme.accentColor : .secondary)
                                .frame(width: 18)

                            VStack(alignment: .leading, spacing: 1) {
                                Text(place.displayName)
                                    .font(.callout.weight(.semibold))
                                    .lineLimit(1)

                                Text(place.subtitle)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.vertical, 5)
                    }
                    .buttonStyle(.plain)
                }
            }

            WorkspacePanelSection(title: "Actions", symbolName: "bolt.fill") {
                WorkspaceActionButton(title: store.isSelectedPlaceSaved ? "Unsave Current" : "Save Current", detail: store.selectedPlace.displayName, symbolName: store.isSelectedPlaceSaved ? "bookmark.slash.fill" : "bookmark.fill", tint: store.appTheme.accentColor) {
                    store.toggleSavedSelectedPlace()
                }

                WorkspaceActionButton(title: "Use Current Location", detail: "Resolve city, county, state, country", symbolName: "location.fill", tint: .blue) {
                    Task { await store.useCurrentLocation() }
                }

                WorkspaceActionButton(title: "Refresh Forecast", detail: store.selectedPlace.displayName, symbolName: "arrow.clockwise", tint: .green) {
                    Task { await store.refresh() }
                }
            }
        }
    }

    private var plannerSections: some View {
        VStack(alignment: .leading, spacing: 12) {
            WorkspacePanelSection(title: "Planner Pages", symbolName: "calendar.badge.clock") {
                ForEach(ProductivityPanel.allCases) { panel in
                    WorkspacePanelButton(title: panel.title, detail: panel.detail, symbolName: panel.symbolName, isSelected: selectedSection == .planner && selectedProductivityPanel == panel) {
                        selectedSection = .planner
                        selectedProductivityPanel = panel
                    }
                }

                WorkspacePanelButton(title: "Alarms", detail: "\(activeAlarmCount) active", symbolName: "clock.badge", isSelected: selectedSection == .clock) {
                    selectedSection = .clock
                }
            }

            WorkspacePanelSection(title: "Planning Status", symbolName: "checklist") {
                WorkspaceSignalRow(title: "Weather alarms", value: "\(activeAlarmCount) active", tint: activeAlarmCount == 0 ? .orange : .green)
                WorkspaceSignalRow(title: "Calendar", value: "Connector", tint: .orange)
                WorkspaceSignalRow(title: "Email tasks", value: "Connector", tint: .orange)
            }
        }
    }

    private var homeSections: some View {
        VStack(alignment: .leading, spacing: 12) {
            WorkspacePanelSection(title: "Home Pages", symbolName: "house.and.flag.fill") {
                ForEach(AspenHomeAutomationCategory.allCases) { category in
                    WorkspacePanelButton(title: category.rawValue, detail: homeDetail(for: category), symbolName: category.symbolName, isSelected: selectedHomeCategory == category) {
                        selectedSection = .homeAutomation
                        selectedHomeCategory = category
                    }
                }
            }

            WorkspacePanelSection(title: "Home Status", symbolName: "sensor.tag.radiowaves.forward.fill") {
                WorkspaceSignalRow(title: "Readiness", value: store.homeAutomationSnapshot.readinessLabel, tint: homeNeedsReview ? .orange : .green)
                WorkspaceSignalRow(title: "Devices online", value: "\(store.homeAutomationSnapshot.onlineDeviceCount)/\(store.homeAutomationSnapshot.devices.count)", tint: .green)
                WorkspaceSignalRow(title: "Low battery", value: "\(store.homeAutomationSnapshot.lowBatteryCount)", tint: store.homeAutomationSnapshot.lowBatteryCount == 0 ? .green : .orange)
            }
        }
    }

    private var securitySections: some View {
        VStack(alignment: .leading, spacing: 12) {
            WorkspacePanelSection(title: "Security Pages", symbolName: "lock.shield.fill") {
                ForEach(AspenSecurityPanel.allCases) { panel in
                    WorkspacePanelButton(title: panel.title, detail: panel.detail, symbolName: panel.symbolName, isSelected: selectedSecurityPanel == panel) {
                        selectedSection = .security
                        selectedSecurityPanel = panel
                    }
                }
            }

            WorkspacePanelSection(title: "Security Status", symbolName: "shield.lefthalf.filled") {
                WorkspaceSignalRow(title: "Aspen Security", value: store.aspenSecuritySnapshot.status, tint: store.aspenSecuritySnapshot.isLive ? .green : .orange)
                WorkspaceSignalRow(title: "Ring", value: store.aspenRingSnapshot.readinessLabel, tint: store.aspenRingSnapshot.provider?.needsAuth == true ? .orange : .blue)
                WorkspaceSignalRow(title: "Network", value: store.aspenNetworkSyncSnapshot.hasEvidence ? "Linked" : "Waiting", tint: store.aspenNetworkSyncSnapshot.hasEvidence ? .green : .orange)
            }
        }
    }

    private var profileSections: some View {
        VStack(alignment: .leading, spacing: 12) {
            WorkspacePanelSection(title: "Profile Pages", symbolName: "person.crop.circle") {
                WorkspacePanelButton(title: "Profile", detail: "name, theme, alerts", symbolName: "person.crop.circle", isSelected: true) {
                    selectedSection = .profile
                }
            }

            WorkspacePanelSection(title: "Display Mode", symbolName: "paintpalette.fill") {
                Picker("Theme", selection: Binding(
                    get: { store.appTheme },
                    set: { store.setAppTheme($0) }
                )) {
                    ForEach(AppDisplayTheme.allCases) { theme in
                        Text(theme.shortTitle).tag(theme)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    private var workspaceContext: WorkspaceInspectorContext {
        switch selectedSection.workspaceRoot {
        case .workspaces:
            return WorkspaceInspectorContext(
                title: "Command Overview",
                detail: "\(store.selectedPlace.displayName) command status",
                status: severeAlertCount == 0 ? "Ready" : "Watch",
                metric: severeAlertCount == 0 ? "clear" : "\(severeAlertCount) alerts",
                symbolName: "square.grid.2x2.fill",
                tint: severeAlertCount == 0 ? store.appTheme.accentColor : .orange
            )
        case .overview:
            let rainChance = forecast.hourlyEntries(limit: 8).map(\.precipitationProbability).max() ?? 0
            return WorkspaceInspectorContext(
                title: "Weather",
                detail: "\(store.selectedPlace.displayName), \(forecast.currentCondition.title)",
                status: "Live",
                metric: "rain \(WeatherFormatters.rounded(rainChance))%",
                symbolName: "cloud.sun.fill",
                tint: forecast.currentCondition.theme.accentColor
            )
        case .planner:
            return WorkspaceInspectorContext(
                title: "Planner",
                detail: "Calendar, email, tasks, clocks",
                status: activeAlarmCount == 0 ? "Setup" : "Armed",
                metric: "\(activeAlarmCount) alarms",
                symbolName: "calendar.badge.clock",
                tint: .orange
            )
        case .homeAutomation:
            let homeNeedsReview = store.homeAutomationSnapshot.source == .notChecked || store.homeAutomationSnapshot.source == .unavailable || store.homeAutomationSnapshot.fakeDataAllowed == true
            return WorkspaceInspectorContext(
                title: "Home Automation",
                detail: store.homeAutomationSnapshot.readinessDetail,
                status: store.homeAutomationSnapshot.readinessLabel,
                metric: "\(store.homeAutomationSnapshot.onlineDeviceCount)/\(store.homeAutomationSnapshot.devices.count)",
                symbolName: "house.and.flag.fill",
                tint: homeNeedsReview ? .orange : .green
            )
        case .security:
            let securityNeedsReview = store.aspenRingSnapshot.provider?.needsAuth == true || !store.aspenSecuritySnapshot.isLive
            return WorkspaceInspectorContext(
                title: "Security",
                detail: store.aspenSecuritySnapshot.nextAction,
                status: store.aspenRingSnapshot.readinessLabel,
                metric: securityMetric,
                symbolName: "lock.shield.fill",
                tint: securityNeedsReview ? .orange : .blue
            )
        case .profile:
            return WorkspaceInspectorContext(
                title: "Profile",
                detail: "\(store.profileName), \(store.appTheme.title) mode",
                status: store.unit.shortTitle,
                metric: "settings",
                symbolName: "person.crop.circle",
                tint: .purple
            )
        default:
            return WorkspaceInspectorContext(
                title: selectedSection.rawValue,
                detail: "Workspace pages",
                status: "Open",
                metric: "active",
                symbolName: selectedSection.symbolName,
                tint: store.appTheme.accentColor
            )
        }
    }

    private var severeAlertCount: Int {
        store.weatherAlerts.filter(\.properties.isSevereRelevant).count
    }

    private var activeAlarmCount: Int {
        store.weatherAlarms.filter(\.isEnabled).count
    }

    private var homeNeedsReview: Bool {
        store.homeAutomationSnapshot.source == .notChecked || store.homeAutomationSnapshot.source == .unavailable || store.homeAutomationSnapshot.fakeDataAllowed == true
    }

    private var securityMetric: String {
        if let score = store.aspenSecuritySnapshot.score {
            return "\(score) score"
        }
        return "\(store.aspenRingSnapshot.ringCameras.count) cams"
    }

    private var inspectorBackground: some View {
        ZStack {
            Color.black.opacity(store.appTheme == .military ? 0.48 : 0.03)
            Color.primary.opacity(0.025)
        }
        .background(.bar)
    }

    private func homeDetail(for category: AspenHomeAutomationCategory) -> String {
        switch category {
        case .overview: return store.homeAutomationSnapshot.readinessLabel
        case .providers: return "\(store.homeAutomationSnapshot.providers.count) providers"
        case .devices: return "\(store.homeAutomationSnapshot.devices.count) devices"
        case .lights: return "\(store.homeAutomationSnapshot.lightAndPlugDevices.count) lights"
        case .locks: return "\(store.homeAutomationSnapshot.doorLocks.count) locks"
        case .routines: return "\(store.homeAutomationSnapshot.routines.count) routines"
        case .events: return "\(store.homeAutomationSnapshot.events.count) events"
        case .bridge: return store.homeAutomationSnapshot.source.label
        }
    }
}

private struct WorkspaceInspectorContext {
    var title: String
    var detail: String
    var status: String
    var metric: String
    var symbolName: String
    var tint: Color
}

private struct WorkspacePanelSection<Content: View>: View {
    var title: String
    var symbolName: String
    private let content: () -> Content

    init(title: String, symbolName: String, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.symbolName = symbolName
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: symbolName)
                .font(.caption.weight(.heavy))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            VStack(alignment: .leading, spacing: 7) {
                content()
            }
        }
    }
}

private struct WorkspaceSignalRow: View {
    var title: String
    var value: String
    var tint: Color

    var body: some View {
        HStack(spacing: 9) {
            Circle()
                .fill(tint)
                .frame(width: 7, height: 7)

            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Spacer(minLength: 0)

            Text(value)
                .font(.caption.weight(.heavy))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct WorkspaceActionButton: View {
    var title: String
    var detail: String
    var symbolName: String
    var tint: Color
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbolName)
                    .font(.callout.weight(.heavy))
                    .foregroundStyle(tint)
                    .frame(width: 30, height: 30)
                    .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.caption.weight(.heavy))
                        .lineLimit(1)

                    Text(detail)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 8)
            .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct WorkspacePanelButton: View {
    var title: String
    var detail: String
    var symbolName: String
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbolName)
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                    .frame(width: 28, height: 28)
                    .background((isSelected ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.045)), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.caption.weight(.heavy))
                        .lineLimit(1)

                    Text(detail)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                if isSelected {
                    Text("OPEN")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(Color.accentColor)
                        .lineLimit(1)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 8)
            .background(isSelected ? Color.accentColor.opacity(0.11) : Color.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? Color.accentColor.opacity(0.28) : Color.clear, lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct ForecastPairView: View {
    var forecast: ForecastResponse
    var unit: TemperatureUnit

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 14) {
                HourlyForecastView(entries: forecast.hourlyEntries(), unit: unit)
                    .frame(width: 520)

                DailyForecastView(entries: forecast.dailyEntries(), unit: unit)
                    .frame(minWidth: 360, maxWidth: .infinity)
            }

            VStack(alignment: .leading, spacing: 14) {
                HourlyForecastView(entries: forecast.hourlyEntries(), unit: unit)
                DailyForecastView(entries: forecast.dailyEntries(), unit: unit)
            }
        }
    }
}

private struct DetailBackground: View {
    var condition: WeatherCondition
    var appTheme: AppDisplayTheme

    var body: some View {
        LinearGradient(
            colors: appTheme.backgroundColors(for: condition),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        .overlay {
            if appTheme == .military {
                Color.black.opacity(0.18)
            } else {
                Rectangle()
                    .fill(.regularMaterial)
                    .opacity(0.55)
            }
        }
    }
}

private struct LoadingForecastView: View {
    @EnvironmentObject private var store: WeatherStore

    var body: some View {
        VStack(spacing: 14) {
            ProgressView()
                .controlSize(.large)

            Text("Loading \(store.selectedPlace.displayName)")
                .font(.title3.weight(.semibold))

            Text("Fetching live forecast data")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial)
    }
}
