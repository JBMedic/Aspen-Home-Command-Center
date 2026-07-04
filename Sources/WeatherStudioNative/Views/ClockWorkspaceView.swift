import SwiftUI

private enum ClockGroupingMode: String, CaseIterable, Identifiable {
    case region = "Region"
    case timeZone = "Time Zone"

    var id: String { rawValue }
}

struct ClockWorkspaceView: View {
    @EnvironmentObject private var store: WeatherStore
    @State private var selectedPlaceID = ""
    @State private var groupingMode: ClockGroupingMode = .region
    @State private var alarmTitle = ""
    @State private var alarmTime = Date()
    @State private var repeatsDaily = true

    private var places: [WeatherPlace] {
        store.comparisonPlaces
    }

    private var selectedPlace: WeatherPlace {
        places.first { $0.id == selectedPlaceID } ?? store.selectedPlace
    }

    private var selectedTimeZone: TimeZone {
        TimeZone(identifier: store.resolvedTimeZoneIdentifier(for: selectedPlace)) ?? .current
    }

    private var selectedSnapshot: WorldWeatherSnapshot? {
        store.worldSnapshots.first { $0.place.id == selectedPlace.id }
    }

    private var selectedForecast: ForecastResponse? {
        if selectedPlace.id == store.selectedPlace.id {
            return store.forecast
        }

        return selectedSnapshot?.forecast
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: store.stabilityModeEnabled ? 60 : 5)) { timeline in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ClockCommandHeader(
                        place: selectedPlace,
                        forecast: selectedForecast,
                        snapshot: selectedSnapshot,
                        now: timeline.date,
                        timeZone: selectedTimeZone,
                        unit: store.unit,
                        profileName: store.profileName,
                        enabledAlarmCount: store.weatherAlarms.filter(\.isEnabled).count,
                        nextAlarm: nextEnabledAlarm(after: timeline.date),
                        appTheme: store.appTheme,
                        reduceMotion: store.stabilityModeEnabled
                    )

                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .top, spacing: 14) {
                            clockBoard(now: timeline.date)
                                .frame(minWidth: 520, maxWidth: .infinity)

                            alarmPanel(now: timeline.date)
                                .frame(width: 360)
                        }

                        VStack(alignment: .leading, spacing: 14) {
                            clockBoard(now: timeline.date)
                            alarmPanel(now: timeline.date)
                        }
                    }
                }
                .frame(maxWidth: 1240, alignment: .topLeading)
                .frame(maxWidth: .infinity, alignment: .top)
                .padding(18)
            }
            .onAppear {
                if selectedPlaceID.isEmpty {
                    selectedPlaceID = store.selectedPlace.id
                }
            }
        }
    }

    private func clockBoard(now: Date) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Clock Workspaces")
                        .font(.title3.weight(.bold))

                    Text("\(places.count) city pages grouped by region or time zone")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Picker("Group", selection: $groupingMode) {
                    ForEach(ClockGroupingMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 188)
            }

            ForEach(groupedPlaces, id: \.title) { group in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: groupingMode == .region ? "map.fill" : "globe")
                            .foregroundStyle(store.appTheme.accentColor)

                        Text(group.title)
                            .font(.headline.weight(.semibold))

                        Text("\(group.places.count)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(store.appTheme.accentColor)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(store.appTheme.accentColor.opacity(0.12), in: Capsule())
                    }

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], spacing: 10) {
                        ForEach(group.places) { place in
                            ClockCityTile(
                                place: place,
                                now: now,
                                timeZone: TimeZone(identifier: store.resolvedTimeZoneIdentifier(for: place)) ?? .current,
                                isSelected: place.id == selectedPlace.id,
                                snapshot: store.worldSnapshots.first { $0.place.id == place.id },
                                unit: store.unit,
                                appTheme: store.appTheme
                            ) {
                                selectedPlaceID = place.id
                                alarmTitle = "\(place.displayName) weather alarm"
                            }
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(panelBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(store.appTheme.panelStroke)
        }
    }

    private func alarmPanel(now: Date) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Alarm Clock")
                    .font(.title3.weight(.bold))

                Text("Create alarms against the selected city time zone")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Picker("City", selection: $selectedPlaceID) {
                ForEach(places) { place in
                    Text(place.displayName).tag(place.id)
                }
            }
            .labelsHidden()

            VStack(alignment: .leading, spacing: 8) {
                Label(selectedPlace.subtitle, systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                Label("\(selectedTimeZone.identifier.replacingOccurrences(of: "_", with: " ")) · \(ClockFormatting.offsetLabel(for: selectedTimeZone, at: now))", systemImage: "clock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            TextField("Alarm title", text: $alarmTitle)
                .textFieldStyle(.roundedBorder)

            DatePicker("Time", selection: $alarmTime, displayedComponents: .hourAndMinute)
                .environment(\.timeZone, selectedTimeZone)

            Toggle("Repeat daily", isOn: $repeatsDaily)
                .toggleStyle(.switch)

            Button {
                store.addAlarm(
                    for: selectedPlace,
                    title: alarmTitle,
                    date: alarmTime,
                    repeatsDaily: repeatsDaily
                )
                alarmTitle = ""
            } label: {
                Label("Add Alarm", systemImage: "plus.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(store.appTheme.accentColor)

            Divider()

            HStack {
                Text("Active Alarms")
                    .font(.headline.weight(.semibold))

                Spacer()

                Text("\(store.weatherAlarms.filter(\.isEnabled).count) on")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(store.appTheme.accentColor)
            }

            if store.weatherAlarms.isEmpty {
                EmptyClockAlarmsView(appTheme: store.appTheme)
            } else {
                VStack(spacing: 9) {
                    ForEach(store.weatherAlarms) { alarm in
                        AlarmRowView(
                            alarm: alarm,
                            now: now,
                            appTheme: store.appTheme,
                            toggle: { store.toggleAlarm(alarm) },
                            delete: { store.deleteAlarm(alarm) }
                        )
                    }
                }
            }
        }
        .padding(16)
        .background(panelBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(store.appTheme.panelStroke)
        }
    }

    private var groupedPlaces: [ClockPlaceGroup] {
        let grouped = Dictionary(grouping: places) { place in
            switch groupingMode {
            case .region:
                ClockFormatting.regionTitle(for: store.resolvedTimeZoneIdentifier(for: place))
            case .timeZone:
                store.resolvedTimeZoneIdentifier(for: place).replacingOccurrences(of: "_", with: " ")
            }
        }

        return grouped
            .map { ClockPlaceGroup(title: $0.key, places: $0.value.sorted { $0.displayName < $1.displayName }) }
            .sorted { $0.title < $1.title }
    }

    private var panelBackground: AnyShapeStyle {
        store.appTheme == .military ? AnyShapeStyle(Color.black.opacity(0.34)) : AnyShapeStyle(.regularMaterial)
    }

    private func nextEnabledAlarm(after date: Date) -> WeatherAlarm? {
        store.weatherAlarms
            .filter(\.isEnabled)
            .sorted { first, second in
                let firstDate = first.nextFireDate(after: date) ?? .distantFuture
                let secondDate = second.nextFireDate(after: date) ?? .distantFuture
                return firstDate < secondDate
            }
            .first
    }
}

private struct ClockPlaceGroup {
    var title: String
    var places: [WeatherPlace]
}

private struct ClockCommandHeader: View {
    var place: WeatherPlace
    var forecast: ForecastResponse?
    var snapshot: WorldWeatherSnapshot?
    var now: Date
    var timeZone: TimeZone
    var unit: TemperatureUnit
    var profileName: String
    var enabledAlarmCount: Int
    var nextAlarm: WeatherAlarm?
    var appTheme: AppDisplayTheme
    var reduceMotion: Bool

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 20) {
                dashboardCopy

                Spacer(minLength: 8)

                SunMoonCycleScene(
                    now: now,
                    timeZone: timeZone,
                    daily: today,
                    appTheme: appTheme,
                    reduceMotion: reduceMotion
                )
                .frame(width: 360, height: 250)
            }

            VStack(alignment: .leading, spacing: 18) {
                dashboardCopy

                SunMoonCycleScene(
                    now: now,
                    timeZone: timeZone,
                    daily: today,
                    appTheme: appTheme,
                    reduceMotion: reduceMotion
                )
                .frame(maxWidth: .infinity, minHeight: 220, maxHeight: 260)
            }
        }
        .padding(22)
        .background(headerBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.panelStroke)
        }
    }

    private var dashboardCopy: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 8) {
                ClockBadge(title: "Daily Dashboard", symbolName: "square.grid.2x2.fill", appTheme: appTheme)
                ClockBadge(title: ClockFormatting.offsetLabel(for: timeZone, at: now), symbolName: "globe", appTheme: appTheme)
                ClockBadge(title: ClockFormatting.dayDeltaLabel(for: timeZone, now: now), symbolName: "calendar", appTheme: appTheme)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(greetingMessage)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(appTheme.accentColor)
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)

                Text(place.displayName)
                    .font(.system(size: 42, weight: .bold, design: appTheme == .military ? .monospaced : .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Text(place.subtitle)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Text(ClockFormatting.timeLabel(for: now, in: timeZone, appTheme: appTheme))
                .font(.system(size: 62, weight: .heavy, design: appTheme == .military ? .monospaced : .rounded))
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            HStack(spacing: 10) {
                Text(ClockFormatting.dateLabel(for: now, in: timeZone))
                    .font(.headline.weight(.semibold))

                Text(timeZone.localizedName(for: .shortStandard, locale: .autoupdatingCurrent) ?? timeZone.abbreviation(for: now) ?? timeZone.identifier)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(appTheme.accentColor)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 142), spacing: 9)], alignment: .leading, spacing: 9) {
                ForEach(dashboardTiles) { tile in
                    ClockDashboardTile(tile: tile, appTheme: appTheme)
                }
            }
            .frame(maxWidth: 690, alignment: .leading)
        }
    }

    private var dailyEntries: [DailyForecastEntry] {
        forecast?.dailyEntries() ?? []
    }

    private var today: DailyForecastEntry? {
        dailyEntries.first
    }

    private var moonPhase: MoonPhase {
        MoonPhase(date: now)
    }

    private var greetingMessage: String {
        let greeting = ClockFormatting.dayGreeting(for: now, in: timeZone)
        let name = ClockFormatting.greetingName(from: profileName)
        let feels = forecast.map { "\(WeatherFormatters.rounded($0.current.apparentTemperature))\(unit.symbol)" } ?? snapshot?.feelsLikeLabel

        if let feels {
            return "\(greeting), \(name). Right now it feels like \(feels) in \(place.displayName)."
        }

        return "\(greeting), \(name). Weather is syncing for \(place.displayName)."
    }

    private var dashboardTiles: [ClockDashboardItem] {
        let zoneName = timeZone.localizedName(for: .shortStandard, locale: .autoupdatingCurrent) ?? timeZone.abbreviation(for: now) ?? timeZone.identifier
        let currentCondition = forecast?.currentCondition ?? snapshot?.condition
        let feelsLike = forecast.map { "\(WeatherFormatters.rounded($0.current.apparentTemperature))\(unit.symbol)" } ?? snapshot?.feelsLikeLabel ?? "--"
        let sunrise = ClockFormatting.timeLabel(fromDaily: today?.sunrise, in: timeZone, appTheme: appTheme)
        let sunset = ClockFormatting.timeLabel(fromDaily: today?.sunset, in: timeZone, appTheme: appTheme)
        let nextSunrise = ClockFormatting.nextSolarDate(\.sunrise, entries: dailyEntries, now: now, timeZone: timeZone)
        let nextSunset = ClockFormatting.nextSolarDate(\.sunset, entries: dailyEntries, now: now, timeZone: timeZone)
        let alarmDetail = nextAlarm
            .flatMap { $0.nextFireDate(after: now) }
            .map { ClockFormatting.compactDateTimeLabel(for: $0, in: nextAlarm?.timeZone ?? timeZone) } ?? "\(enabledAlarmCount) active"

        return [
            ClockDashboardItem(title: "Clock", value: ClockFormatting.timeLabel(for: now, in: timeZone, appTheme: appTheme), detail: zoneName, symbolName: "clock.fill"),
            ClockDashboardItem(title: "Weather", value: feelsLike, detail: currentCondition?.title ?? "syncing", symbolName: currentCondition?.symbolName ?? "cloud.sun.fill"),
            ClockDashboardItem(title: "Alarm", value: nextAlarm?.title ?? "None set", detail: alarmDetail, symbolName: "alarm.fill"),
            ClockDashboardItem(title: "Sunrise", value: sunrise, detail: ClockFormatting.countdownLabel(until: nextSunrise, from: now), symbolName: "sunrise.fill"),
            ClockDashboardItem(title: "Sunset", value: sunset, detail: ClockFormatting.countdownLabel(until: nextSunset, from: now), symbolName: "sunset.fill"),
            ClockDashboardItem(title: "Moon Shade", value: "\(moonPhase.shadePercent)%", detail: "\(moonPhase.name) · \(moonPhase.illuminationPercent)% lit", symbolName: "moon.fill")
        ]
    }

    private var headerBackground: AnyShapeStyle {
        appTheme == .military ? AnyShapeStyle(Color.black.opacity(0.34)) : AnyShapeStyle(.regularMaterial)
    }
}

private struct ClockDashboardItem: Identifiable {
    var id: String { title }
    var title: String
    var value: String
    var detail: String
    var symbolName: String
}

private struct ClockDashboardTile: View {
    var tile: ClockDashboardItem
    var appTheme: AppDisplayTheme

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: tile.symbolName)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(appTheme.accentColor)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 2) {
                Text(tile.title)
                    .font(appTheme == .military ? .caption2.monospaced().weight(.bold) : .caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(tile.value)
                    .font(appTheme == .military ? .callout.monospaced().weight(.bold) : .callout.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.66)

                Text(tile.detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
        }
        .padding(10)
        .frame(minHeight: 72, alignment: .topLeading)
        .background(Color.black.opacity(appTheme == .military ? 0.22 : 0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.accentColor.opacity(appTheme == .military ? 0.24 : 0.12))
        }
    }
}

private struct ClockCityTile: View {
    var place: WeatherPlace
    var now: Date
    var timeZone: TimeZone
    var isSelected: Bool
    var snapshot: WorldWeatherSnapshot?
    var unit: TemperatureUnit
    var appTheme: AppDisplayTheme
    var select: () -> Void

    var body: some View {
        Button(action: select) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "clock")
                        .foregroundStyle(isSelected ? appTheme.accentColor : .secondary)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(place.displayName)
                            .font(.headline.weight(.semibold))
                            .lineLimit(1)

                        Text(place.country ?? place.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()
                }

                Text(ClockFormatting.timeLabel(for: now, in: timeZone, appTheme: appTheme))
                    .font(.system(size: 28, weight: .heavy, design: appTheme == .military ? .monospaced : .rounded))
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                HStack(spacing: 8) {
                    Text(ClockFormatting.offsetLabel(for: timeZone, at: now))
                    Text(ClockFormatting.dayDeltaLabel(for: timeZone, now: now))
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

                if let snapshot {
                    HStack(spacing: 6) {
                        Image(systemName: snapshot.condition.symbolName)
                            .foregroundStyle(appTheme.accentColor)

                        Text(snapshot.temperatureLabel)
                            .fontWeight(.bold)

                        Text(snapshot.condition.title)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .font(.caption)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 142, alignment: .topLeading)
            .background(tileBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? appTheme.accentColor.opacity(0.62) : appTheme.panelStroke)
            }
        }
        .buttonStyle(.plain)
    }

    private var tileBackground: Color {
        isSelected ? appTheme.accentColor.opacity(0.12) : Color.black.opacity(appTheme == .military ? 0.18 : 0.06)
    }
}

private struct AlarmRowView: View {
    var alarm: WeatherAlarm
    var now: Date
    var appTheme: AppDisplayTheme
    var toggle: () -> Void
    var delete: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: toggle) {
                Image(systemName: alarm.isEnabled ? "alarm.fill" : "alarm")
                    .foregroundStyle(alarm.isEnabled ? appTheme.accentColor : .secondary)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            .help(alarm.isEnabled ? "Disable alarm" : "Enable alarm")

            VStack(alignment: .leading, spacing: 3) {
                Text(alarm.title)
                    .font(.callout.weight(.semibold))
                    .lineLimit(1)

                Text("\(alarm.placeName) · \(alarm.regionName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(nextFireLabel)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(alarm.isEnabled ? appTheme.accentColor : .secondary)
                    .lineLimit(1)
            }

            Spacer()

            Text(timeLabel)
                .font(.system(.headline, design: appTheme == .military ? .monospaced : .rounded).weight(.heavy))
                .foregroundStyle(alarm.isEnabled ? .primary : .secondary)

            Button(action: delete) {
                Image(systemName: "trash")
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("Delete alarm")
        }
        .padding(10)
        .background(Color.black.opacity(appTheme == .military ? 0.18 : 0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.panelStroke)
        }
    }

    private var timeLabel: String {
        let hour = alarm.hour
        let minute = String(format: "%02d", alarm.minute)

        if appTheme == .military {
            return String(format: "%02d:%02d", hour, alarm.minute)
        }

        let displayHour = hour % 12 == 0 ? 12 : hour % 12
        return "\(displayHour):\(minute) \(hour >= 12 ? "PM" : "AM")"
    }

    private var nextFireLabel: String {
        guard alarm.isEnabled else { return "Disabled" }

        if let nextDate = alarm.nextFireDate(after: now) {
            let formatter = DateFormatter()
            formatter.locale = .autoupdatingCurrent
            formatter.timeZone = alarm.timeZone
            formatter.dateFormat = "EEE, MMM d 'at' h:mm a"
            return alarm.repeatsDaily ? "Next \(formatter.string(from: nextDate))" : "One-time \(formatter.string(from: nextDate))"
        }

        return alarm.repeatsDaily ? "Repeats daily" : "One-time alarm"
    }
}

private struct EmptyClockAlarmsView: View {
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "alarm.waves.left.and.right")
                .font(.title2)
                .foregroundStyle(appTheme.accentColor)

            Text("No alarms yet")
                .font(.headline.weight(.semibold))

            Text("Pick a city, choose a time, and add the first weather alarm.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(appTheme == .military ? 0.18 : 0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct ClockBadge: View {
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

private struct SunMoonCycleScene: View {
    var now: Date
    var timeZone: TimeZone
    var daily: DailyForecastEntry?
    var appTheme: AppDisplayTheme
    var reduceMotion: Bool

    private var moonPhase: MoonPhase {
        MoonPhase(date: now)
    }

    private var sunriseDate: Date? {
        ClockFormatting.dateTime(fromDaily: daily?.sunrise, in: timeZone)
    }

    private var sunsetDate: Date? {
        ClockFormatting.dateTime(fromDaily: daily?.sunset, in: timeZone)
    }

    private var isDaylight: Bool {
        if let sunriseDate, let sunsetDate {
            return now >= sunriseDate && now < sunsetDate
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let hour = calendar.component(.hour, from: now)
        return hour >= 6 && hour < 18
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let point = celestialPoint(in: size)

            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(sceneGradient)
                    .overlay(alignment: .topTrailing) {
                        scanSweep(size: size)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                if !isDaylight {
                    nightSky(size: size)
                }

                sunArc(size: size)
                    .stroke(appTheme.accentColor.opacity(0.34), style: StrokeStyle(lineWidth: 2, dash: [7, 8]))

                HorizonBand()
                    .fill(.black.opacity(appTheme == .military ? 0.30 : 0.18))
                    .frame(height: size.height * 0.30)
                    .position(x: size.width / 2, y: size.height * 0.86)

                Group {
                    if isDaylight {
                        SunBody(appTheme: appTheme)
                            .frame(width: 58, height: 58)
                    } else {
                        MoonPhaseBody(phase: moonPhase, appTheme: appTheme)
                            .frame(width: 60, height: 60)
                    }
                }
                .position(point)
                .shadow(color: appTheme.accentColor.opacity(0.42), radius: 22)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.55), value: now)

                sceneLabels
                    .padding(14)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)

                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(.white.opacity(appTheme == .military ? 0.12 : 0.18))
            }
        }
    }

    private var sceneGradient: LinearGradient {
        if appTheme == .military {
            return LinearGradient(
                colors: isDaylight
                    ? [Color(red: 0.02, green: 0.18, blue: 0.08), Color(red: 0.02, green: 0.09, blue: 0.06)]
                    : [Color(red: 0.00, green: 0.05, blue: 0.04), Color(red: 0.02, green: 0.12, blue: 0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        return LinearGradient(
            colors: isDaylight
                ? [Color.blue.opacity(0.40), Color.cyan.opacity(0.22), Color.green.opacity(0.14)]
                : [Color(red: 0.03, green: 0.08, blue: 0.18), Color(red: 0.07, green: 0.15, blue: 0.24), Color.black.opacity(0.26)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var sceneLabels: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                ScenePill(title: "Sunrise", value: ClockFormatting.timeLabel(fromDaily: daily?.sunrise, in: timeZone, appTheme: appTheme), appTheme: appTheme)
                ScenePill(title: "Sunset", value: ClockFormatting.timeLabel(fromDaily: daily?.sunset, in: timeZone, appTheme: appTheme), appTheme: appTheme)
            }

            HStack(spacing: 8) {
                ScenePill(title: "Moon shade", value: "\(moonPhase.shadePercent)%", appTheme: appTheme)
                ScenePill(title: "Phase", value: moonPhase.name, appTheme: appTheme)
            }
        }
    }

    private func celestialPoint(in size: CGSize) -> CGPoint {
        let progress = isDaylight
            ? ClockFormatting.daylightProgress(now: now, sunrise: sunriseDate, sunset: sunsetDate, timeZone: timeZone)
            : ClockFormatting.nightProgress(now: now, sunrise: sunriseDate, sunset: sunsetDate, timeZone: timeZone)
        let clampedProgress = min(1, max(0, progress))
        let x = 34 + (size.width - 68) * clampedProgress
        let arcHeight = size.height * (isDaylight ? 0.48 : 0.36)
        let baseline = size.height * (isDaylight ? 0.72 : 0.64)
        let y = baseline - sin(clampedProgress * .pi) * arcHeight
        return CGPoint(x: x, y: y)
    }

    private func sunArc(size: CGSize) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 34, y: size.height * 0.72))

        for step in 0...48 {
            let progress = CGFloat(step) / 48
            let x = 34 + (size.width - 68) * progress
            let y = size.height * 0.72 - sin(progress * .pi) * size.height * 0.48
            path.addLine(to: CGPoint(x: x, y: y))
        }

        return path
    }

    private func nightSky(size: CGSize) -> some View {
        ForEach(0..<18, id: \.self) { index in
            let x = CGFloat((index * 47) % 100) / 100 * size.width
            let y = CGFloat((index * 31) % 58) / 100 * size.height + 12
            Circle()
                .fill(.white.opacity(index.isMultiple(of: 3) ? 0.70 : 0.36))
                .frame(width: index.isMultiple(of: 4) ? 3 : 2, height: index.isMultiple(of: 4) ? 3 : 2)
                .position(x: x, y: y)
        }
    }

    private func scanSweep(size: CGSize) -> some View {
        let second = Calendar.current.component(.second, from: now)
        return LinearGradient(
            colors: [
                .white.opacity(0.00),
                appTheme.accentColor.opacity(appTheme == .military ? 0.15 : 0.10),
                .white.opacity(0.00)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .frame(width: size.width * 0.45, height: size.height * 1.4)
        .rotationEffect(.degrees(Double(second) * 1.4))
        .offset(x: size.width * 0.05, y: -size.height * 0.12)
    }
}

private struct SunBody: View {
    var appTheme: AppDisplayTheme

    var body: some View {
        ZStack {
            Circle()
                .fill(appTheme == .military ? appTheme.accentColor.opacity(0.20) : Color.yellow.opacity(0.22))
                .scaleEffect(1.55)

            Circle()
                .fill(appTheme == .military ? appTheme.accentColor : Color.yellow)

            ForEach(0..<10, id: \.self) { ray in
                Capsule()
                    .fill(appTheme == .military ? appTheme.accentColor.opacity(0.70) : Color.yellow.opacity(0.78))
                    .frame(width: 3, height: 12)
                    .offset(y: -42)
                    .rotationEffect(.degrees(Double(ray) * 36))
            }
        }
    }
}

private struct MoonPhaseBody: View {
    var phase: MoonPhase
    var appTheme: AppDisplayTheme

    var body: some View {
        GeometryReader { proxy in
            let diameter = min(proxy.size.width, proxy.size.height)
            let shadowOffset = CGFloat(cos(phase.phase * 2 * .pi)) * diameter * 0.46

            ZStack {
                Circle()
                    .fill(.white.opacity(appTheme == .military ? 0.86 : 0.94))

                Circle()
                    .fill(.black.opacity(appTheme == .military ? 0.82 : 0.68))
                    .frame(width: diameter, height: diameter)
                    .offset(x: shadowOffset)
                    .clipShape(Circle())

                Circle()
                    .stroke(appTheme.accentColor.opacity(0.45), lineWidth: 2)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

private struct ScenePill: View {
    var title: String
    var value: String
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)

            Text(value)
                .font(appTheme == .military ? .caption.monospaced().weight(.bold) : .caption.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(Color.black.opacity(appTheme == .military ? 0.28 : 0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct HorizonBand: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.height * 0.35))

        for step in 0...32 {
            let progress = CGFloat(step) / 32
            let x = rect.width * progress
            let y = rect.height * (0.35 + 0.12 * sin(progress * .pi * 2))
            path.addLine(to: CGPoint(x: x, y: y))
        }

        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct MoonPhase {
    var phase: Double
    var illumination: Double
    var name: String

    init(date: Date) {
        let synodicMonth = 29.53058867
        let referenceNewMoon = Date(timeIntervalSince1970: 947182440)
        let days = date.timeIntervalSince(referenceNewMoon) / 86_400
        let rawPhase = (days.truncatingRemainder(dividingBy: synodicMonth) + synodicMonth).truncatingRemainder(dividingBy: synodicMonth) / synodicMonth

        phase = rawPhase
        illumination = (1 - cos(2 * .pi * rawPhase)) / 2
        name = Self.name(for: rawPhase)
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

private struct AnalogClockFace: View {
    var now: Date
    var timeZone: TimeZone
    var appTheme: AppDisplayTheme

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            let radius = size / 2
            let components = dateComponents
            let hour = Double((components.hour ?? 0) % 12)
            let minute = Double(components.minute ?? 0)
            let second = Double(components.second ?? 0)
            let hourAngle = Angle.degrees((hour + minute / 60) * 30)
            let minuteAngle = Angle.degrees((minute + second / 60) * 6)
            let secondAngle = Angle.degrees(second * 6)

            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(faceGradient)
                    .overlay(animatedSweep(size: size))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                ForEach(0..<60, id: \.self) { tick in
                    Capsule()
                        .fill(tick % 5 == 0 ? appTheme.accentColor.opacity(0.82) : Color.secondary.opacity(0.34))
                        .frame(width: tick % 5 == 0 ? 3 : 1, height: tick % 5 == 0 ? 14 : 7)
                        .offset(y: -radius + 24)
                        .rotationEffect(.degrees(Double(tick) * 6))
                }

                clockHand(angle: hourAngle, length: radius * 0.42, width: 6, color: .primary)
                clockHand(angle: minuteAngle, length: radius * 0.60, width: 4, color: appTheme.accentColor)
                clockHand(angle: secondAngle, length: radius * 0.68, width: 2, color: appTheme == .military ? .white : .red)

                Circle()
                    .fill(appTheme.accentColor)
                    .frame(width: 12, height: 12)

                VStack {
                    Spacer()

                    Text(ClockFormatting.offsetLabel(for: timeZone, at: now))
                        .font(.caption.monospaced().weight(.bold))
                        .foregroundStyle(appTheme.accentColor)
                        .padding(.bottom, 26)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private var dateComponents: DateComponents {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.dateComponents([.hour, .minute, .second], from: now)
    }

    private var faceGradient: LinearGradient {
        if appTheme == .military {
            return LinearGradient(
                colors: [
                    Color(red: 0.02, green: 0.16, blue: 0.08),
                    Color(red: 0.01, green: 0.05, blue: 0.04)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        return LinearGradient(
            colors: [
                Color.blue.opacity(0.26),
                Color.cyan.opacity(0.14),
                Color.black.opacity(0.08)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private func animatedSweep(size: CGFloat) -> some View {
        let second = Double(dateComponents.second ?? 0)
        return AngularGradient(
            colors: [
                appTheme.accentColor.opacity(0.00),
                appTheme.accentColor.opacity(0.20),
                appTheme.accentColor.opacity(0.00)
            ],
            center: .center,
            angle: .degrees(second * 6)
        )
        .frame(width: size * 1.6, height: size * 1.6)
    }

    private func clockHand(angle: Angle, length: CGFloat, width: CGFloat, color: Color) -> some View {
        Capsule()
            .fill(color)
            .frame(width: width, height: length)
            .offset(y: -length / 2)
            .rotationEffect(angle)
            .shadow(color: color.opacity(0.25), radius: 8)
    }
}

private enum ClockFormatting {
    static func timeLabel(for date: Date, in timeZone: TimeZone, appTheme: AppDisplayTheme) -> String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.timeZone = timeZone
        formatter.dateFormat = appTheme == .military ? "HH:mm:ss" : "h:mm:ss a"
        return formatter.string(from: date)
    }

    static func dateLabel(for date: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.timeZone = timeZone
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: date)
    }

    static func timeLabel(fromDaily value: String?, in timeZone: TimeZone, appTheme: AppDisplayTheme) -> String {
        guard let date = dateTime(fromDaily: value, in: timeZone) else { return "--" }

        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.timeZone = timeZone
        formatter.dateFormat = appTheme == .military ? "HH:mm" : "h:mm a"
        return formatter.string(from: date)
    }

    static func compactDateTimeLabel(for date: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.timeZone = timeZone
        formatter.dateFormat = "EEE h:mm a"
        return formatter.string(from: date)
    }

    static func dateTime(fromDaily value: String?, in timeZone: TimeZone) -> Date? {
        guard let value else { return nil }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
        return formatter.date(from: value)
    }

    static func countdownLabel(until date: Date?, from now: Date) -> String {
        guard let date else { return "countdown unavailable" }

        let remaining = max(0, Int(date.timeIntervalSince(now).rounded()))
        if remaining < 60 { return "in \(remaining)s" }

        let hours = remaining / 3600
        let minutes = (remaining % 3600) / 60

        if hours > 0 {
            return "in \(hours)h \(minutes)m"
        }

        return "in \(minutes)m"
    }

    static func nextSolarDate(
        _ keyPath: KeyPath<DailyForecastEntry, String>,
        entries: [DailyForecastEntry],
        now: Date,
        timeZone: TimeZone
    ) -> Date? {
        for entry in entries {
            guard let date = dateTime(fromDaily: entry[keyPath: keyPath], in: timeZone) else { continue }
            if date > now {
                return date
            }
        }

        guard let first = entries.first,
              let fallback = dateTime(fromDaily: first[keyPath: keyPath], in: timeZone) else {
            return nil
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(byAdding: .day, value: 1, to: fallback)
    }

    static func dayGreeting(for date: Date, in timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let hour = calendar.component(.hour, from: date)

        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "Good night"
        }
    }

    static func greetingName(from profileName: String) -> String {
        let trimmed = profileName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "Jared" }

        if trimmed.localizedCaseInsensitiveContains("jared") {
            return "Jared"
        }

        let firstName = trimmed.split(separator: " ").first.map(String.init) ?? trimmed
        return firstName.prefix(1).uppercased() + firstName.dropFirst()
    }

    static func daylightProgress(now: Date, sunrise: Date?, sunset: Date?, timeZone: TimeZone) -> CGFloat {
        if let sunrise, let sunset, sunset > sunrise {
            return CGFloat(now.timeIntervalSince(sunrise) / sunset.timeIntervalSince(sunrise))
        }

        return fallbackDayProgress(now: now, timeZone: timeZone)
    }

    static func nightProgress(now: Date, sunrise: Date?, sunset: Date?, timeZone: TimeZone) -> CGFloat {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        if let sunrise, let sunset {
            if now < sunrise,
               let previousSunset = calendar.date(byAdding: .day, value: -1, to: sunset),
               sunrise > previousSunset {
                return CGFloat(now.timeIntervalSince(previousSunset) / sunrise.timeIntervalSince(previousSunset))
            }

            if now >= sunset,
               let nextSunrise = calendar.date(byAdding: .day, value: 1, to: sunrise),
               nextSunrise > sunset {
                return CGFloat(now.timeIntervalSince(sunset) / nextSunrise.timeIntervalSince(sunset))
            }
        }

        return fallbackDayProgress(now: now, timeZone: timeZone)
    }

    static func offsetLabel(for timeZone: TimeZone, at date: Date) -> String {
        let seconds = timeZone.secondsFromGMT(for: date)
        let sign = seconds >= 0 ? "+" : "-"
        let minutes = abs(seconds) / 60
        return String(format: "UTC%@%02d:%02d", sign, minutes / 60, minutes % 60)
    }

    static func dayDeltaLabel(for timeZone: TimeZone, now: Date) -> String {
        let localDay = Calendar.current.ordinality(of: .day, in: .era, for: now) ?? 0
        var targetCalendar = Calendar(identifier: .gregorian)
        targetCalendar.timeZone = timeZone
        let targetDay = targetCalendar.ordinality(of: .day, in: .era, for: now) ?? localDay
        let delta = targetDay - localDay

        switch delta {
        case ..<0: return "Yesterday"
        case 0: return "Today"
        case 1: return "Tomorrow"
        default: return "\(delta) days ahead"
        }
    }

    static func regionTitle(for timeZoneIdentifier: String) -> String {
        let prefix = timeZoneIdentifier.split(separator: "/").first.map(String.init) ?? "Local"

        switch prefix {
        case "America": return "Americas"
        case "Europe": return "Europe"
        case "Asia": return "Asia"
        case "Africa": return "Africa"
        case "Australia": return "Australia"
        case "Pacific": return "Pacific"
        case "Atlantic": return "Atlantic"
        case "Indian": return "Indian Ocean"
        case "Antarctica": return "Antarctica"
        default: return "Local"
        }
    }

    private static func fallbackDayProgress(now: Date, timeZone: TimeZone) -> CGFloat {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let components = calendar.dateComponents([.hour, .minute, .second], from: now)
        let seconds = Double((components.hour ?? 0) * 3600 + (components.minute ?? 0) * 60 + (components.second ?? 0))
        return CGFloat(seconds / 86_400)
    }
}
