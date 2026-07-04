import SwiftUI

struct OverviewDashboardView: View {
    @EnvironmentObject private var store: WeatherStore
    var forecast: ForecastResponse

    private var current: CurrentWeather { forecast.current }
    private var condition: WeatherCondition { forecast.currentCondition }
    private var today: DailyForecastEntry? { forecast.dailyEntries().first }
    private var nextHours: [HourlyForecastEntry] { forecast.hourlyEntries(limit: 12) }

    private var placeTimeZone: TimeZone {
        TimeZone(identifier: store.resolvedTimeZoneIdentifier(for: store.selectedPlace)) ?? .current
    }

    private var severeAlerts: [WeatherAlertFeature] {
        store.weatherAlerts.filter(\.properties.isSevereRelevant)
    }

    private var nextAlarm: WeatherAlarm? {
        store.weatherAlarms
            .filter(\.isEnabled)
            .sorted { first, second in
                let firstDate = first.nextFireDate() ?? .distantFuture
                let secondDate = second.nextFireDate() ?? .distantFuture
                return firstDate < secondDate
            }
            .first
    }

    var body: some View {
        let interval: TimeInterval = store.stabilityModeEnabled ? 120 : 30

        TimelineView(.periodic(from: .now, by: interval)) { timeline in
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 14) {
                    commandSummary(now: timeline.date)
                        .frame(minWidth: 470, maxWidth: .infinity)

                    VStack(spacing: 14) {
                        readinessPanel
                        workspacePanel(now: timeline.date)
                    }
                    .frame(width: 390)
                }

                VStack(alignment: .leading, spacing: 14) {
                    commandSummary(now: timeline.date)
                    readinessPanel
                    workspacePanel(now: timeline.date)
                }
            }
        }
    }

    private func commandSummary(now: Date) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 8) {
                        OverviewBadge(title: appTheme == .military ? "WX COMMAND" : "Overview", symbolName: "sparkles.rectangle.stack", appTheme: appTheme)
                        OverviewBadge(title: readiness.title, symbolName: readiness.symbolName, appTheme: appTheme)
                        OverviewBadge(title: alertHeadline, symbolName: severeAlerts.isEmpty ? "checkmark.shield.fill" : "exclamationmark.triangle.fill", appTheme: appTheme)
                    }

                    Text(greeting(now: now))
                        .font(appTheme == .military ? .headline.monospaced().weight(.bold) : .headline.weight(.bold))
                        .foregroundStyle(appTheme.accentColor)
                        .lineLimit(2)
                        .minimumScaleFactor(0.78)

                    Text(store.selectedPlace.displayName)
                        .font(.system(size: 40, weight: .heavy, design: appTheme == .military ? .monospaced : .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)

                    Text(store.selectedPlace.subtitle)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer()

                OverviewConditionOrb(condition: condition, score: readiness.score, appTheme: appTheme)
                    .frame(width: 142, height: 142)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], alignment: .leading, spacing: 10) {
                ForEach(primaryMetrics(now: now)) { metric in
                    OverviewMetricTile(metric: metric, appTheme: appTheme)
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Next 12 Hours", systemImage: "chart.bar.xaxis")
                        .font(.headline.weight(.bold))

                    Spacer()

                    Text(rainWindow)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(appTheme.accentColor)
                }

                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(nextHours.prefix(8)) { hour in
                        OverviewHourBar(entry: hour, unit: store.unit, appTheme: appTheme)
                    }
                }
                .frame(minHeight: 108)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 210), spacing: 10)], alignment: .leading, spacing: 10) {
                ForEach(actionItems) { action in
                    OverviewActionTile(action: action, appTheme: appTheme)
                }
            }
        }
        .padding(18)
        .background(panelBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.panelStroke)
        }
    }

    private var readinessPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(appTheme == .military ? "READINESS" : "Weather Readiness")
                        .font(appTheme == .military ? .headline.monospaced().weight(.bold) : .headline.weight(.bold))

                    Text(readiness.detail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer()

                Text("\(readiness.score)")
                    .font(.system(size: 42, weight: .heavy, design: appTheme == .military ? .monospaced : .rounded))
                    .foregroundStyle(readiness.color)
                    .contentTransition(.numericText())
            }

            ProgressView(value: Double(readiness.score), total: 100)
                .tint(readiness.color)

            VStack(spacing: 8) {
                OverviewStatusRow(label: "Comfort", value: comfortLabel, symbolName: "thermometer.medium", appTheme: appTheme)
                OverviewStatusRow(label: "Hazards", value: hazardStatus, symbolName: severeAlerts.isEmpty ? "shield.checkered" : "exclamationmark.triangle.fill", appTheme: appTheme)
                OverviewStatusRow(label: "Rain window", value: rainWindow, symbolName: "cloud.rain.fill", appTheme: appTheme)
            }
        }
        .padding(14)
        .background(panelBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.panelStroke)
        }
    }

    private func workspacePanel(now: Date) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Workspaces")
                    .font(.headline.weight(.bold))

                Spacer()

                Text("\(store.comparisonPlaces.count) places")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(appTheme.accentColor)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 9)], alignment: .leading, spacing: 9) {
                OverviewWorkspaceTile(title: "Radar", value: radarValue, detail: store.radarStatusText, symbolName: "dot.radiowaves.left.and.right", appTheme: appTheme)
                OverviewWorkspaceTile(title: "Cities", value: "\(store.worldSnapshots.count)", detail: "world boards synced", symbolName: "building.2.crop.circle", appTheme: appTheme)
                OverviewWorkspaceTile(title: "Clock", value: clockValue(now: now), detail: nextAlarmDetail(now: now), symbolName: "clock.badge", appTheme: appTheme)
                OverviewWorkspaceTile(title: "Security", value: securityValue, detail: store.aspenSecurityStatusText, symbolName: "lock.shield.fill", appTheme: appTheme)
                OverviewWorkspaceTile(title: "Network", value: networkSyncValue, detail: store.aspenNetworkSyncStatusText, symbolName: "network.badge.shield.half.filled", appTheme: appTheme)
                OverviewWorkspaceTile(title: "Home", value: homeAutomationValue, detail: store.homeAutomationStatusText, symbolName: "house.and.flag.fill", appTheme: appTheme)
                OverviewWorkspaceTile(title: "Climate", value: climateValue, detail: store.climateStatusText, symbolName: "globe.americas.fill", appTheme: appTheme)
            }
        }
        .padding(14)
        .background(panelBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.panelStroke)
        }
    }

    private func primaryMetrics(now: Date) -> [OverviewMetric] {
        let rainChance = nextHours.map(\.precipitationProbability).max() ?? 0
        let uvIndex = nextHours.first?.uvIndex ?? today?.uvIndexMax ?? 0
        let sunrise = today.map { WeatherFormatters.compactTimeLabel(fromDateTime: $0.sunrise) } ?? "--"
        let sunset = today.map { WeatherFormatters.compactTimeLabel(fromDateTime: $0.sunset) } ?? "--"
        let moon = OverviewMoonPhase(date: now)

        return [
            OverviewMetric(title: "Feels Like", value: "\(WeatherFormatters.rounded(current.apparentTemperature))\(store.unit.symbol)", detail: comfortLabel, symbolName: "thermometer.medium"),
            OverviewMetric(title: "Rain Risk", value: "\(WeatherFormatters.rounded(rainChance))%", detail: rainWindow, symbolName: "cloud.rain.fill"),
            OverviewMetric(title: "Wind", value: "\(WeatherFormatters.rounded(current.windSpeed)) \(store.unit.windDisplayUnit)", detail: "Gusts \(WeatherFormatters.rounded(current.windGusts))", symbolName: "wind"),
            OverviewMetric(title: "Humidity", value: "\(WeatherFormatters.rounded(current.relativeHumidity))%", detail: "Dew \(WeatherFormatters.rounded(nextHours.first?.dewPoint ?? current.apparentTemperature))\(store.unit.symbol)", symbolName: "humidity.fill"),
            OverviewMetric(title: "Sun", value: "\(sunrise) / \(sunset)", detail: today.map { WeatherFormatters.durationHours($0.daylightDuration) } ?? "daylight syncing", symbolName: "sun.horizon.fill"),
            OverviewMetric(title: "Moon Shade", value: "\(moon.shadePercent)%", detail: "\(moon.name) · \(moon.illuminationPercent)% lit", symbolName: "moon.fill"),
            OverviewMetric(title: "UV", value: WeatherFormatters.rounded(uvIndex), detail: uvIndex >= 7 ? "High exposure" : "Routine exposure", symbolName: "sun.max.fill"),
            OverviewMetric(title: "Alerts", value: severeAlerts.isEmpty ? "Clear" : "\(severeAlerts.count)", detail: alertHeadline, symbolName: severeAlerts.isEmpty ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
        ]
    }

    private var actionItems: [OverviewAction] {
        var items: [OverviewAction] = []
        let rainChance = nextHours.map(\.precipitationProbability).max() ?? 0
        let maxTemp = today?.temperatureMax ?? current.temperature
        let windGusts = current.windGusts

        if !severeAlerts.isEmpty {
            items.append(OverviewAction(title: "Weather warning", detail: severeAlerts.first?.properties.headline ?? "Review active severe alert feed", symbolName: "exclamationmark.triangle.fill", priority: .high))
        } else {
            items.append(OverviewAction(title: "No severe warning", detail: store.alertStatusText, symbolName: "checkmark.shield.fill", priority: .normal))
        }

        let networkSync = store.aspenNetworkSyncSnapshot
        if networkSync.hasEvidence {
            if networkSync.securityScore < 65 {
                items.append(OverviewAction(title: "Network security watch", detail: networkSync.securitySummary, symbolName: "network.badge.shield.half.filled", priority: .medium))
            } else {
                items.append(OverviewAction(title: "Network sync ready", detail: "\(networkSync.securityPosture) · \(networkSync.optimizationPosture)", symbolName: "checkmark.seal.fill", priority: .normal))
            }
        } else {
            items.append(OverviewAction(title: "Publish Network sync", detail: "Aspen Home Command Center is waiting for Aspen Command Network evidence.", symbolName: "square.and.arrow.down.fill", priority: .medium))
        }

        if rainChance >= 45 {
            items.append(OverviewAction(title: "Rain gear", detail: "\(WeatherFormatters.rounded(rainChance))% max chance in the next 12 hours", symbolName: "umbrella.fill", priority: .medium))
        } else {
            items.append(OverviewAction(title: "Low rain risk", detail: "\(WeatherFormatters.rounded(rainChance))% max chance in the next 12 hours", symbolName: "cloud.sun.fill", priority: .normal))
        }

        if maxTemp >= heatThreshold {
            items.append(OverviewAction(title: "Heat watch", detail: "High near \(WeatherFormatters.rounded(maxTemp))\(store.unit.symbol)", symbolName: "thermometer.sun.fill", priority: .medium))
        }

        if windGusts >= windGustThreshold {
            items.append(OverviewAction(title: "Wind gusts", detail: "Gusts near \(WeatherFormatters.rounded(windGusts)) \(store.unit.windDisplayUnit)", symbolName: "wind", priority: .medium))
        }

        if let nextAlarm {
            items.append(OverviewAction(title: "Next alarm", detail: "\(nextAlarm.title) · \(nextAlarmTime)", symbolName: "alarm.fill", priority: .normal))
        }

        return Array(items.prefix(4))
    }

    private var readiness: OverviewReadiness {
        var score = 100
        var reasons: [String] = []

        if !severeAlerts.isEmpty {
            score -= 35
            reasons.append("active severe feed")
        }

        let rainChance = nextHours.map(\.precipitationProbability).max() ?? 0
        if rainChance >= 60 {
            score -= 18
            reasons.append("rain likely")
        } else if rainChance >= 35 {
            score -= 10
            reasons.append("rain possible")
        }

        if current.windGusts >= windGustThreshold {
            score -= 12
            reasons.append("gusty wind")
        }

        let feels = current.apparentTemperature
        if feels >= heatThreshold || feels <= coldThreshold {
            score -= 12
            reasons.append("comfort strain")
        }

        let clamped = max(0, min(100, score))
        let detail = reasons.isEmpty ? "Stable conditions for the current plan." : reasons.joined(separator: " · ")

        if clamped >= 82 {
            return OverviewReadiness(score: clamped, title: "Ready", detail: detail, symbolName: "checkmark.seal.fill", color: appTheme.accentColor)
        }

        if clamped >= 62 {
            return OverviewReadiness(score: clamped, title: "Watch", detail: detail, symbolName: "eye.fill", color: .yellow)
        }

        return OverviewReadiness(score: clamped, title: "Guarded", detail: detail, symbolName: "exclamationmark.triangle.fill", color: .red)
    }

    private var rainWindow: String {
        let target = nextHours.first { $0.precipitationProbability >= 35 || $0.precipitation > 0.02 || $0.rain > 0.02 || $0.showers > 0.02 }
        guard let target else {
            let maxRain = nextHours.map(\.precipitationProbability).max() ?? 0
            return "Low risk · \(WeatherFormatters.rounded(maxRain))% max"
        }

        return "\(WeatherFormatters.rounded(target.precipitationProbability))% near \(WeatherFormatters.hourLabel(fromDateTime: target.time))"
    }

    private var comfortLabel: String {
        let feels = current.apparentTemperature
        if feels >= heatThreshold { return "Hot stress" }
        if feels <= coldThreshold { return "Cold stress" }
        if current.relativeHumidity >= 80 { return "Humid" }
        return "Comfortable"
    }

    private var hazardStatus: String {
        severeAlerts.isEmpty ? store.alertStatusText : severeAlerts.first?.properties.event ?? "Active alert"
    }

    private var alertHeadline: String {
        severeAlerts.isEmpty ? "No severe alert" : "\(severeAlerts.count) severe"
    }

    private var radarValue: String {
        store.radarCatalog?.latestFrame == nil ? "Pending" : "Live"
    }

    private var climateValue: String {
        store.climateSummary == nil ? "Pending" : "2035"
    }

    private var securityValue: String {
        let snapshot = store.aspenSecuritySnapshot
        if store.isLoadingAspenSecurity { return "Checking" }
        if snapshot.isLive {
            return snapshot.score.map { "\($0)" } ?? snapshot.status.capitalized
        }
        return "Offline"
    }

    private var networkSyncValue: String {
        let snapshot = store.aspenNetworkSyncSnapshot
        if store.isLoadingAspenNetworkSync { return "Checking" }
        if snapshot.hasEvidence {
            return "\(snapshot.securityScore)"
        }
        return "Pending"
    }

    private var homeAutomationValue: String {
        let snapshot = store.homeAutomationSnapshot
        if store.isLoadingHomeAutomation { return "Checking" }
        if snapshot.source == .unavailable { return "Missing" }
        return snapshot.readinessLabel
    }

    private func clockValue(now: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.timeZone = placeTimeZone
        formatter.dateFormat = appTheme == .military ? "HH:mm" : "h:mm a"
        return formatter.string(from: now)
    }

    private func nextAlarmDetail(now: Date) -> String {
        guard let nextAlarm else {
            return "\(store.weatherAlarms.filter(\.isEnabled).count) active alarms"
        }

        guard let date = nextAlarm.nextFireDate(after: now) else {
            return nextAlarm.placeName
        }

        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.timeZone = nextAlarm.timeZone
        formatter.dateFormat = "EEE h:mm a"
        return "\(nextAlarm.title) · \(formatter.string(from: date))"
    }

    private var nextAlarmTime: String {
        guard let nextAlarm,
              let nextDate = nextAlarm.nextFireDate() else {
            return "not scheduled"
        }

        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.timeZone = nextAlarm.timeZone
        formatter.dateFormat = "EEE h:mm a"
        return formatter.string(from: nextDate)
    }

    private func greeting(now: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = placeTimeZone
        let hour = calendar.component(.hour, from: now)
        let salutation: String

        switch hour {
        case 5..<12: salutation = "Good morning"
        case 12..<17: salutation = "Good afternoon"
        case 17..<22: salutation = "Good evening"
        default: salutation = "Good night"
        }

        return "\(salutation), Jared. Right now it feels like \(WeatherFormatters.rounded(current.apparentTemperature))\(store.unit.symbol)."
    }

    private var heatThreshold: Double {
        store.unit == .fahrenheit ? 90 : 32
    }

    private var coldThreshold: Double {
        store.unit == .fahrenheit ? 32 : 0
    }

    private var windGustThreshold: Double {
        store.unit == .fahrenheit ? 30 : 48
    }

    private var appTheme: AppDisplayTheme {
        store.appTheme
    }

    private var panelBackground: AnyShapeStyle {
        appTheme == .military ? AnyShapeStyle(Color.black.opacity(0.34)) : AnyShapeStyle(.regularMaterial)
    }
}

private struct OverviewReadiness {
    var score: Int
    var title: String
    var detail: String
    var symbolName: String
    var color: Color
}

private struct OverviewMetric: Identifiable {
    var id: String { title }
    var title: String
    var value: String
    var detail: String
    var symbolName: String
}

private struct OverviewAction: Identifiable {
    enum Priority {
        case normal
        case medium
        case high
    }

    var id: String { title }
    var title: String
    var detail: String
    var symbolName: String
    var priority: Priority
}

private struct OverviewBadge: View {
    var title: String
    var symbolName: String
    var appTheme: AppDisplayTheme

    var body: some View {
        Label(title, systemImage: symbolName)
            .font(.caption.weight(.bold))
            .foregroundStyle(appTheme.accentColor)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(appTheme.accentColor.opacity(0.12), in: Capsule())
            .overlay {
                Capsule()
                    .stroke(appTheme.accentColor.opacity(0.22))
            }
    }
}

private struct OverviewMetricTile: View {
    var metric: OverviewMetric
    var appTheme: AppDisplayTheme

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: metric.symbolName)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(appTheme.accentColor)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 3) {
                Text(metric.title)
                    .font(appTheme == .military ? .caption2.monospaced().weight(.bold) : .caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(metric.value)
                    .font(appTheme == .military ? .headline.monospaced().weight(.bold) : .headline.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.66)

                Text(metric.detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
        }
        .padding(10)
        .frame(minHeight: 78, alignment: .topLeading)
        .background(Color.black.opacity(appTheme == .military ? 0.22 : 0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.accentColor.opacity(appTheme == .military ? 0.22 : 0.10))
        }
    }
}

private struct OverviewConditionOrb: View {
    @EnvironmentObject private var store: WeatherStore

    var condition: WeatherCondition
    var score: Int
    var appTheme: AppDisplayTheme

    var body: some View {
        let interval: TimeInterval = store.stabilityModeEnabled ? 60 : 10

        TimelineView(.periodic(from: .now, by: interval)) { timeline in
            let pulse = store.stabilityModeEnabled ? 0 : sin(timeline.date.timeIntervalSinceReferenceDate * 1.6) * 0.05

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                appTheme.accentColor.opacity(0.40),
                                Color.black.opacity(appTheme == .military ? 0.28 : 0.10)
                            ],
                            center: .center,
                            startRadius: 10,
                            endRadius: 82
                        )
                    )
                    .scaleEffect(1 + pulse)

                Circle()
                    .stroke(appTheme.accentColor.opacity(0.32), lineWidth: 2)

                VStack(spacing: 6) {
                    Image(systemName: condition.symbolName)
                        .symbolRenderingMode(.hierarchical)
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(appTheme.accentColor)

                    Text("\(score)")
                        .font(.system(size: 30, weight: .heavy, design: appTheme == .military ? .monospaced : .rounded))

                    Text("SCORE")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct OverviewHourBar: View {
    var entry: HourlyForecastEntry
    var unit: TemperatureUnit
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(spacing: 6) {
            Text(WeatherFormatters.hourLabel(fromDateTime: entry.time))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)

            ZStack(alignment: .bottom) {
                Capsule()
                    .fill(Color.black.opacity(appTheme == .military ? 0.24 : 0.10))
                    .frame(width: 18, height: 62)

                Capsule()
                    .fill(barColor)
                    .frame(width: 18, height: max(8, 62 * CGFloat(min(1, max(0.08, entry.precipitationProbability / 100)))))
            }

            Image(systemName: entry.condition.symbolName)
                .font(.caption)
                .foregroundStyle(appTheme.accentColor)

            Text("\(WeatherFormatters.rounded(entry.temperature))\(unit.symbol)")
                .font(.caption2.weight(.bold))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private var barColor: Color {
        switch entry.condition.theme {
        case .storm: return .red
        case .rain: return .blue
        case .snow: return .cyan
        default: return appTheme.accentColor
        }
    }
}

private struct OverviewActionTile: View {
    var action: OverviewAction
    var appTheme: AppDisplayTheme

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: action.symbolName)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(priorityColor)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 3) {
                Text(action.title)
                    .font(.callout.weight(.semibold))
                    .lineLimit(1)

                Text(action.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .topLeading)
        .background(priorityColor.opacity(action.priority == .normal ? 0.08 : 0.13), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(priorityColor.opacity(action.priority == .normal ? 0.12 : 0.30))
        }
    }

    private var priorityColor: Color {
        switch action.priority {
        case .normal: return appTheme.accentColor
        case .medium: return .yellow
        case .high: return .red
        }
    }
}

private struct OverviewStatusRow: View {
    var label: String
    var value: String
    var symbolName: String
    var appTheme: AppDisplayTheme

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbolName)
                .foregroundStyle(appTheme.accentColor)
                .frame(width: 18)

            Text(label)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .fontWeight(.semibold)
                .lineLimit(1)
                .minimumScaleFactor(0.70)
        }
        .font(.caption)
    }
}

private struct OverviewWorkspaceTile: View {
    var title: String
    var value: String
    var detail: String
    var symbolName: String
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Image(systemName: symbolName)
                    .foregroundStyle(appTheme.accentColor)
                Spacer()
            }

            Text(value)
                .font(appTheme == .military ? .title3.monospaced().weight(.bold) : .title3.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)

            Text(detail)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(11)
        .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
        .background(Color.black.opacity(appTheme == .military ? 0.22 : 0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.panelStroke)
        }
    }
}

private struct OverviewMoonPhase {
    var illumination: Double
    var name: String

    init(date: Date) {
        let synodicMonth = 29.53058867
        let referenceNewMoon = Date(timeIntervalSince1970: 947182440)
        let days = date.timeIntervalSince(referenceNewMoon) / 86_400
        let phase = (days.truncatingRemainder(dividingBy: synodicMonth) + synodicMonth).truncatingRemainder(dividingBy: synodicMonth) / synodicMonth
        illumination = (1 - cos(2 * .pi * phase)) / 2
        name = Self.name(for: phase)
    }

    var illuminationPercent: Int {
        Int((illumination * 100).rounded())
    }

    var shadePercent: Int {
        max(0, min(100, 100 - illuminationPercent))
    }

    private static func name(for phase: Double) -> String {
        switch phase {
        case 0..<0.03, 0.97...1: return "New moon"
        case 0.03..<0.22: return "Waxing crescent"
        case 0.22..<0.28: return "First quarter"
        case 0.28..<0.47: return "Waxing gibbous"
        case 0.47..<0.53: return "Full moon"
        case 0.53..<0.72: return "Waning gibbous"
        case 0.72..<0.78: return "Last quarter"
        default: return "Waning crescent"
        }
    }
}
