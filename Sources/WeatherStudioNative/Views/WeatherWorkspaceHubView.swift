import SwiftUI

struct WeatherWorkspaceHubView: View {
    @EnvironmentObject private var store: WeatherStore
    var forecast: ForecastResponse
    @Binding var selectedSection: WeatherWorkspaceSection

    private var condition: WeatherCondition { forecast.currentCondition }
    private var current: CurrentWeather { forecast.current }
    private var today: DailyForecastEntry? { forecast.dailyEntries().first }
    private var nextHours: [HourlyForecastEntry] { forecast.hourlyEntries(limit: 12) }
    private var severeAlerts: [WeatherAlertFeature] { store.weatherAlerts.filter(\.properties.isSevereRelevant) }
    private var emergencyAlerts: [WeatherAlertFeature] { store.weatherAlerts.filter(\.properties.shouldPopEmergencyWarning) }

    var body: some View {
        let interval: TimeInterval = store.stabilityModeEnabled ? 120 : 30

        TimelineView(.periodic(from: .now, by: interval)) { timeline in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    workspaceContent(now: timeline.date)
                }
                .frame(maxWidth: 1240, alignment: .topLeading)
                .frame(maxWidth: .infinity, alignment: .top)
                .padding(18)
            }
        }
    }

    private func workspaceContent(now: Date) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            WeatherWorkspaceCommandStrip(
                placeName: store.selectedPlace.displayName,
                subtitle: store.selectedPlace.subtitle,
                greeting: greeting(now: now),
                temperature: "\(WeatherFormatters.rounded(current.temperature))\(store.unit.symbol)",
                conditionTitle: condition.title,
                detail: commandDetail,
                status: commandStatus,
                symbolName: condition.symbolName,
                tint: commandTint,
                appTheme: store.appTheme
            )

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 226, maximum: 310), spacing: 14)],
                alignment: .leading,
                spacing: 14
            ) {
                ForEach(workspaceCards(now: now)) { card in
                    WeatherWorkspaceCard(
                        card: card,
                        phase: pulsePhase(now: now, offset: Double(card.id.hashValue % 11)),
                        appTheme: store.appTheme
                    ) {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selectedSection = card.destination
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private func workspaceCards(now: Date) -> [WeatherWorkspaceCardModel] {
        [
            weatherCommandCard(now: now),
            planningCommandCard,
            homeAutomationCard,
            securityCard,
            climateCard,
            profileCard
        ]
    }

    private func weatherCommandCard(now: Date) -> WeatherWorkspaceCardModel {
        let score = weatherReadinessScore
        return WeatherWorkspaceCardModel(
            id: "weather-command",
            destination: .overview,
            group: .weather,
            title: "Weather",
            subtitle: "forecast + places",
            status: severeAlerts.isEmpty ? "LIVE" : "WATCH",
            detail: commandDetail,
            progress: Double(score) / 100,
            level: levelLabel(for: score),
            symbolName: "sparkles.rectangle.stack.fill",
            tint: commandTint,
            isAttention: !severeAlerts.isEmpty
        )
    }

    private var planningCommandCard: WeatherWorkspaceCardModel {
        let taskCount = generatedTaskCount
        let activeAlarms = store.weatherAlarms.filter(\.isEnabled).count

        return WeatherWorkspaceCardModel(
            id: "planning-command",
            destination: .planner,
            group: .planning,
            title: "Planning",
            subtitle: "calendar + mail + tasks",
            status: "SETUP",
            detail: "\(taskCount) tasks · \(activeAlarms) alarms · calendar/email connectors ready",
            progress: taskCount > 0 ? 0.68 : 0.42,
            level: taskCount > 0 ? "L3" : "L2",
            symbolName: "calendar.badge.clock",
            tint: .mint,
            isAttention: true
        )
    }

    private var securityCard: WeatherWorkspaceCardModel {
        let snapshot = store.aspenSecuritySnapshot
        let ring = store.aspenRingSnapshot
        let score = snapshot.score ?? (snapshot.isLive ? 72 : 26)
        let status: String

        if store.isLoadingAspenSecurity {
            status = "CHECK"
        } else if snapshot.isLive {
            status = "LIVE"
        } else if ring.source == .unavailable {
            status = "OFFLINE"
        } else {
            status = ring.readinessLabel.uppercased()
        }

        return WeatherWorkspaceCardModel(
            id: "security-ring",
            destination: .security,
            group: .aspen,
            title: "Security + Ring",
            subtitle: "cameras + alerts",
            status: status,
            detail: "Ring \(ring.readinessLabel) · \(ring.ringCameras.count) cameras · \(ring.ringAlerts.count) alerts",
            progress: Double(max(12, min(100, score))) / 100,
            level: levelLabel(for: score),
            symbolName: "lock.shield.fill",
            tint: securityTint,
            isAttention: !snapshot.isLive || !ring.ringAlerts.isEmpty || ring.provider?.needsAuth == true
        )
    }

    private var homeAutomationCard: WeatherWorkspaceCardModel {
        let snapshot = store.homeAutomationSnapshot
        let providerCount = max(snapshot.providers.count, 1)
        let progress: Double

        if snapshot.source == .unavailable || snapshot.fakeDataAllowed == true {
            progress = 0.18
        } else if snapshot.providers.isEmpty {
            progress = 0.34
        } else {
            progress = min(1, 0.20 + (Double(snapshot.connectedProviders.count) / Double(providerCount)) * 0.80)
        }

        return WeatherWorkspaceCardModel(
            id: "home-automation",
            destination: .homeAutomation,
            group: .aspen,
            title: "Home",
            subtitle: "automation + routines",
            status: store.isLoadingHomeAutomation ? "SYNC" : snapshot.readinessLabel.uppercased(),
            detail: "\(snapshot.connectedProviders.count)/\(snapshot.providers.count) providers · \(snapshot.devices.count) devices · \(snapshot.routines.count) routines",
            progress: progress,
            level: snapshot.connectedProviders.isEmpty ? "L2" : "L4",
            symbolName: "house.and.flag.fill",
            tint: .mint,
            isAttention: snapshot.source == .unavailable || snapshot.fakeDataAllowed == true || !snapshot.providersNeedingAttention.isEmpty
        )
    }

    private var climateCard: WeatherWorkspaceCardModel {
        let summary = store.climateSummary
        let progress = summary == nil ? 0.36 : 0.78
        let detail: String

        if let summary {
            detail = "\(summary.yearLabel) model · avg \(WeatherFormatters.rounded(summary.averageTemperature))\(summary.unit.symbol) · \(summary.hotDays) hot days"
        } else {
            detail = store.climateStatusText
        }

        return WeatherWorkspaceCardModel(
            id: "climate",
            destination: .climate,
            group: .weather,
            title: "Climate + Radar",
            subtitle: "weather intelligence",
            status: summary == nil ? "PENDING" : "MODEL",
            detail: detail,
            progress: progress,
            level: summary == nil ? "L2" : "L4",
            symbolName: "globe.americas.fill",
            tint: .yellow,
            isAttention: summary == nil
        )
    }

    private var profileCard: WeatherWorkspaceCardModel {
        let hasName = !store.profileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return WeatherWorkspaceCardModel(
            id: "profile",
            destination: .profile,
            group: .account,
            title: "Profile",
            subtitle: "theme + preferences",
            status: hasName ? "SET" : "OPEN",
            detail: "\(profileDisplayName) · \(store.appTheme.title) mode · \(store.unit.shortTitle)",
            progress: hasName ? 0.86 : 0.48,
            level: hasName ? "L4" : "L2",
            symbolName: "person.crop.circle.fill",
            tint: .purple,
            isAttention: !hasName
        )
    }

    private var commandDetail: String {
        let rainChance = nextHours.map(\.precipitationProbability).max() ?? 0
        return "Feels \(WeatherFormatters.rounded(current.apparentTemperature))\(store.unit.symbol) · rain \(WeatherFormatters.rounded(rainChance))% · wind \(WeatherFormatters.rounded(current.windSpeed)) \(store.unit.windDisplayUnit)"
    }

    private var commandStatus: String {
        if !emergencyAlerts.isEmpty { return "\(emergencyAlerts.count) emergency" }
        if !severeAlerts.isEmpty { return "\(severeAlerts.count) weather watch" }
        return "Live weather command"
    }

    private var commandTint: Color {
        if !emergencyAlerts.isEmpty { return .red }
        if !severeAlerts.isEmpty { return .orange }
        if store.appTheme == .military { return store.appTheme.accentColor }
        return condition.theme.accentColor
    }

    private var weatherReadinessScore: Int {
        var score = 100
        let rainChance = nextHours.map(\.precipitationProbability).max() ?? 0
        let apparent = current.apparentTemperature
        let windGust = current.windGusts
        let hotThreshold = store.unit == .fahrenheit ? 90.0 : 32.0
        let coldThreshold = store.unit == .fahrenheit ? 32.0 : 0.0

        score -= severeAlerts.count * 18
        if rainChance >= 55 { score -= 12 }
        if apparent >= hotThreshold || apparent <= coldThreshold { score -= 10 }
        if windGust >= 35 { score -= 10 }
        if let visibility = nextHours.first?.visibility, visibility < 1609 { score -= 8 }

        return max(12, min(100, score))
    }

    private var generatedTaskCount: Int {
        var count = 2
        if !severeAlerts.isEmpty { count += 1 }
        if store.aspenRingSnapshot.provider?.needsAuth == true { count += 1 }
        if !store.homeAutomationSnapshot.providersNeedingAttention.isEmpty { count += 1 }
        if !store.aspenNetworkSyncSnapshot.hasEvidence { count += 1 }
        if store.weatherAlarms.filter(\.isEnabled).isEmpty { count += 1 }
        return count
    }

    private var securityTint: Color {
        if store.aspenRingSnapshot.provider?.needsAuth == true { return .orange }
        if store.aspenSecuritySnapshot.isLive { return .green }
        return .red
    }

    private var profileDisplayName: String {
        let trimmed = store.profileName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "Jared" }

        if trimmed.localizedCaseInsensitiveContains("jared") {
            return "Jared"
        }

        let firstName = trimmed.split(separator: " ").first.map(String.init) ?? trimmed
        return firstName.prefix(1).uppercased() + firstName.dropFirst()
    }

    private func greeting(now: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: store.resolvedTimeZoneIdentifier(for: store.selectedPlace)) ?? .current
        let hour = calendar.component(.hour, from: now)

        switch hour {
        case 5..<12:
            return "Good morning, \(profileDisplayName)."
        case 12..<17:
            return "Good afternoon, \(profileDisplayName)."
        case 17..<22:
            return "Good evening, \(profileDisplayName)."
        default:
            return "Good night, \(profileDisplayName)."
        }
    }

    private func placeTimeLabel(_ now: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.timeZone = TimeZone(identifier: store.resolvedTimeZoneIdentifier(for: store.selectedPlace)) ?? .current
        formatter.dateFormat = store.appTheme == .military ? "HH:mm" : "h:mm a"
        return formatter.string(from: now)
    }

    private func pulsePhase(now: Date, offset: Double) -> Double {
        (sin(now.timeIntervalSinceReferenceDate * 1.35 + offset) + 1) / 2
    }

    private func levelLabel(for score: Int) -> String {
        switch score {
        case 85...100: return "L5"
        case 70..<85: return "L4"
        case 50..<70: return "L3"
        case 30..<50: return "L2"
        default: return "L1"
        }
    }

    private func workspaceTitleFont(size: CGFloat) -> Font {
        store.appTheme == .military
            ? .system(size: size, weight: .heavy, design: .monospaced)
            : .system(size: size, weight: .heavy, design: .rounded)
    }
}

private enum WeatherWorkspaceHubGroup: String, CaseIterable, Identifiable {
    case all
    case weather
    case planning
    case aspen
    case account

    static var allCases: [WeatherWorkspaceHubGroup] {
        [.all, .weather, .planning, .aspen, .account]
    }

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "All"
        case .weather: "Weather"
        case .planning: "Planning"
        case .aspen: "Home"
        case .account: "Account"
        }
    }

    var subtitle: String {
        switch self {
        case .all: "everything"
        case .weather: "forecast + radar"
        case .planning: "calendar + tasks"
        case .aspen: "security + automation"
        case .account: "profile + mode"
        }
    }

    var symbolName: String {
        switch self {
        case .all: "square.grid.2x2.fill"
        case .weather: "cloud.sun.fill"
        case .planning: "calendar.badge.clock"
        case .aspen: "house.and.flag.fill"
        case .account: "person.crop.circle.fill"
        }
    }
}

private struct WeatherWorkspaceCardModel: Identifiable {
    var id: String
    var destination: WeatherWorkspaceSection
    var group: WeatherWorkspaceHubGroup
    var title: String
    var subtitle: String
    var status: String
    var detail: String
    var progress: Double
    var level: String
    var symbolName: String
    var tint: Color
    var isAttention: Bool

    var percentLabel: String {
        "\(Int((max(0, min(1, progress)) * 100).rounded()))%"
    }
}

private struct WeatherWorkspaceCommandStrip: View {
    var placeName: String
    var subtitle: String
    var greeting: String
    var temperature: String
    var conditionTitle: String
    var detail: String
    var status: String
    var symbolName: String
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(tint.opacity(appTheme == .military ? 0.22 : 0.16))

                Image(systemName: symbolName)
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 74, height: 74)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text("Aspen Home Command Center")
                        .font(titleFont(size: 24))
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    Text(status)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(tint)
                        .lineLimit(1)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(tint.opacity(0.14), in: Capsule())
                }

                Text("\(placeName) · \(subtitle)")
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(greeting)
                    .font(.headline.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text("\(conditionTitle) · \(detail)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 4) {
                Text(temperature)
                    .font(.system(size: 44, weight: .heavy, design: appTheme == .military ? .monospaced : .rounded))
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Text(conditionTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(16)
        .background(cardFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.panelStroke)
        }
    }

    private var cardFill: Color {
        appTheme == .military
            ? Color.black.opacity(0.42)
            : Color(nsColor: .controlBackgroundColor).opacity(0.82)
    }

    private func titleFont(size: CGFloat) -> Font {
        appTheme == .military
            ? .system(size: size, weight: .heavy, design: .monospaced)
            : .system(size: size, weight: .heavy, design: .rounded)
    }
}

private struct WeatherWorkspaceCard: View {
    var card: WeatherWorkspaceCardModel
    var phase: Double
    var appTheme: AppDisplayTheme
    var action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 10) {
                    WeatherWorkspaceIcon(symbolName: card.symbolName, tint: card.tint, phase: phase, isLive: card.status == "LIVE" || card.status == "LINKED")

                    Spacer()

                    HStack(spacing: 7) {
                        if card.isAttention {
                            Circle()
                                .fill(card.tint)
                                .frame(width: 8, height: 8)
                        }

                        Text(card.status)
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(card.tint)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(card.title)
                        .font(titleFont(size: 23))
                        .lineLimit(2)
                        .minimumScaleFactor(0.76)

                    Text(card.subtitle)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    Text(card.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Setup")
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(.secondary)

                        Spacer()

                        Text(card.percentLabel)
                            .font(.caption.weight(.heavy).monospacedDigit())

                        Text(card.level)
                            .font(.caption2.weight(.heavy).monospacedDigit())
                            .foregroundStyle(card.tint)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(card.tint.opacity(0.16), in: Capsule())
                    }

                    WeatherWorkspaceProgressBar(progress: card.progress, tint: card.tint)
                }
            }
            .padding(14)
            .frame(minHeight: 218, alignment: .topLeading)
            .background(cardFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(card.tint.opacity(isHovered ? 0.72 : 0.36), lineWidth: isHovered ? 1.5 : 1)
            }
            .shadow(color: .black.opacity(isHovered ? 0.18 : 0.08), radius: isHovered ? 12 : 5, x: 0, y: isHovered ? 6 : 2)
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }

    private var cardFill: Color {
        appTheme == .military
            ? Color.black.opacity(0.44)
            : Color(nsColor: .controlBackgroundColor).opacity(0.84)
    }

    private func titleFont(size: CGFloat) -> Font {
        appTheme == .military
            ? .system(size: size, weight: .heavy, design: .monospaced)
            : .system(size: size, weight: .heavy, design: .rounded)
    }
}

private struct WeatherWorkspaceIcon: View {
    var symbolName: String
    var tint: Color
    var phase: Double
    var isLive: Bool

    var body: some View {
        ZStack {
            if isLive {
                Circle()
                    .stroke(tint.opacity(0.18 + phase * 0.24), lineWidth: 2)
                    .scaleEffect(1 + phase * 0.22)
            }

            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(tint.opacity(0.16))

            Image(systemName: symbolName)
                .font(.title2.weight(.bold))
                .foregroundStyle(tint)
        }
        .frame(width: 48, height: 48)
    }
}

private struct WeatherWorkspaceProgressBar: View {
    var progress: Double
    var tint: Color

    private var clampedProgress: Double {
        max(0, min(1, progress))
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.secondary.opacity(0.18))

                Capsule()
                    .fill(tint)
                    .frame(width: max(4, proxy.size.width * clampedProgress))
            }
        }
        .frame(height: 7)
    }
}
