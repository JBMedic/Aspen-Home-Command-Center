import SwiftUI

enum AspenHomeAutomationCategory: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case providers = "Providers"
    case devices = "Devices"
    case lights = "Lights"
    case locks = "Locks"
    case routines = "Routines"
    case events = "Events"
    case bridge = "Bridge"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .overview: return "house.and.flag.fill"
        case .providers: return "antenna.radiowaves.left.and.right"
        case .devices: return "sensor.tag.radiowaves.forward.fill"
        case .lights: return "lightbulb.led.fill"
        case .locks: return "lock.fill"
        case .routines: return "switch.2"
        case .events: return "list.bullet.rectangle"
        case .bridge: return "point.3.connected.trianglepath.dotted"
        }
    }
}

struct AspenHomeAutomationWorkspaceView: View {
    @EnvironmentObject private var store: WeatherStore
    @Binding var selectedCategory: AspenHomeAutomationCategory

    var forecast: ForecastResponse

    private var snapshot: AspenHomeAutomationSnapshot {
        store.homeAutomationSnapshot
    }

    private var current: CurrentWeather {
        forecast.current
    }

    private var nextHours: [HourlyForecastEntry] {
        forecast.hourlyEntries(limit: 12)
    }

    private var activeCategory: AspenHomeAutomationCategory {
        selectedCategory
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                categoryHeader
                categoryContent
            }
            .frame(maxWidth: 1060, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .padding(18)
        }
        .task {
            if snapshot.source == .notChecked {
                await store.refreshHomeAutomation()
            }
        }
    }

    private var homeSidebar: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 5) {
                Label("Home Automation", systemImage: "house.and.flag.fill")
                    .font(.headline.weight(.bold))

                Text(store.homeAutomationStatusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)

            ScrollView {
                VStack(spacing: 4) {
                    ForEach(AspenHomeAutomationCategory.allCases) { category in
                        Button {
                            selectedCategory = category
                        } label: {
                            HomeAutomationSidebarRow(
                                category: category,
                                value: sidebarValue(for: category),
                                detail: sidebarDetail(for: category),
                                isSelected: activeCategory == category
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            }

            VStack(alignment: .leading, spacing: 6) {
                HomeAutomationBridgeChip(title: snapshot.readinessLabel, symbolName: readinessSymbol, tint: readinessColor)
                HomeAutomationBridgeChip(title: snapshot.readOnly == true ? "Read Only" : "Guarded", symbolName: snapshot.readOnly == true ? "eye.fill" : "bolt.shield.fill", tint: snapshot.readOnly == true ? .yellow : store.appTheme.accentColor)
            }
            .padding(14)
        }
        .background(.bar)
    }

    private var categoryHeader: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    HomeAutomationBridgeChip(title: "Aspen Home", symbolName: "house.fill", tint: store.appTheme.accentColor)
                    HomeAutomationBridgeChip(title: snapshot.readinessLabel, symbolName: readinessSymbol, tint: readinessColor)
                    HomeAutomationBridgeChip(title: snapshot.source.label, symbolName: snapshot.source == .localSnapshot ? "externaldrive.fill" : "network", tint: .secondary)
                    HomeAutomationBridgeChip(title: store.selectedPlace.displayName, symbolName: "mappin.and.ellipse", tint: store.appTheme.accentColor)
                }

                Text(headerTitle)
                    .font(.system(size: 34, weight: .heavy, design: store.appTheme == .military ? .monospaced : .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)

                Text(snapshot.readinessDetail)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 12)

            VStack(alignment: .trailing, spacing: 10) {
                HomeAutomationStatusOrb(snapshot: snapshot, tint: readinessColor, appTheme: store.appTheme)
                    .frame(width: 132, height: 132)

                Button {
                    Task { await store.refreshHomeAutomation() }
                } label: {
                    Label("Refresh Home", systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoadingHomeAutomation)
            }
        }
        .padding(18)
        .background(panelBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(readinessColor.opacity(0.25))
        }
    }

    @ViewBuilder
    private var categoryContent: some View {
        switch activeCategory {
        case .overview:
            overviewContent
        case .providers:
            providersContent
        case .devices:
            devicesContent(devices: snapshot.devices, title: "Device Inventory", emptyDetail: "The current bridge did not publish device rows. Provider statuses are still available.")
        case .lights:
            devicesContent(devices: snapshot.lightAndPlugDevices, title: "Lights, Plugs, and Switches", emptyDetail: "No light, plug, switch, bulb, or outlet devices are in the live home snapshot.")
        case .locks:
            locksContent
        case .routines:
            routinesContent
        case .events:
            eventsContent
        case .bridge:
            bridgeContent
        }
    }

    private var overviewContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 136), spacing: 10)], alignment: .leading, spacing: 10) {
                HomeAutomationMetricTile(title: "Providers", value: "\(snapshot.providers.count)", detail: "\(snapshot.connectedProviders.count) connected", symbolName: "antenna.radiowaves.left.and.right", tint: store.appTheme.accentColor, appTheme: store.appTheme)
                HomeAutomationMetricTile(title: "Devices", value: "\(snapshot.devices.count)", detail: "\(snapshot.onlineDeviceCount) online", symbolName: "sensor.tag.radiowaves.forward.fill", tint: store.appTheme.accentColor, appTheme: store.appTheme)
                HomeAutomationMetricTile(title: "Lights", value: "\(snapshot.lightAndPlugDevices.count)", detail: "plugs / switches", symbolName: "lightbulb.led.fill", tint: store.appTheme.accentColor, appTheme: store.appTheme)
                HomeAutomationMetricTile(title: "Locks", value: "\(snapshot.doorLocks.count)", detail: "door access", symbolName: "lock.fill", tint: store.appTheme.accentColor, appTheme: store.appTheme)
                HomeAutomationMetricTile(title: "Routines", value: "\(snapshot.routines.count)", detail: "automation rules", symbolName: "switch.2", tint: store.appTheme.accentColor, appTheme: store.appTheme)
                HomeAutomationMetricTile(title: "Events", value: "\(snapshot.events.count)", detail: "recent bridge rows", symbolName: "list.bullet.rectangle", tint: store.appTheme.accentColor, appTheme: store.appTheme)
                HomeAutomationMetricTile(title: "Mode", value: snapshot.readOnly == true ? "Read" : "Guard", detail: snapshot.modeLabel, symbolName: "eye.fill", tint: snapshot.readOnly == true ? .yellow : store.appTheme.accentColor, appTheme: store.appTheme)
                HomeAutomationMetricTile(title: "Fake Data", value: snapshot.fakeDataAllowed == true ? "On" : "Off", detail: snapshot.fakeDataAllowed == true ? "blocked" : "real rows only", symbolName: snapshot.fakeDataAllowed == true ? "xmark.shield.fill" : "checkmark.seal.fill", tint: snapshot.fakeDataAllowed == true ? .red : store.appTheme.accentColor, appTheme: store.appTheme)
            }

            automationWeatherPanel

            providersContent
        }
    }

    private var automationWeatherPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Weather Automation Overlay")
                        .font(.title3.weight(.bold))

                    Text("Uses the forecast as context for home automation readiness. Control stays read-only until Aspen Home allows real actions.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text("Feels \(WeatherFormatters.rounded(current.apparentTemperature))\(store.unit.symbol)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(store.appTheme.accentColor)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 236), spacing: 10)], alignment: .leading, spacing: 10) {
                ForEach(homeAutomationActions) { action in
                    HomeAutomationActionTile(action: action, appTheme: store.appTheme)
                }
            }
        }
        .padding(14)
        .background(panelBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(store.appTheme.panelStroke)
        }
    }

    private var providersContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Provider Bridge", detail: "\(snapshot.connectedProviders.count) connected · \(snapshot.providersNeedingAttention.count) need review", symbolName: "antenna.radiowaves.left.and.right")

            if snapshot.providers.isEmpty {
                HomeAutomationEmptyState(title: "No providers found", detail: "Aspen Home Command Center could not find provider rows in the Aspen Home snapshot.", symbolName: "antenna.radiowaves.left.and.right.slash")
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 10)], alignment: .leading, spacing: 10) {
                    ForEach(snapshot.providers) { provider in
                        HomeAutomationProviderCard(provider: provider, tint: color(for: provider), appTheme: store.appTheme)
                    }
                }
            }
        }
    }

    private func devicesContent(devices: [AspenSecurityDeviceRecord], title: String, emptyDetail: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: title, detail: "\(devices.count) device rows", symbolName: "sensor.tag.radiowaves.forward.fill")

            if devices.isEmpty {
                HomeAutomationEmptyState(title: "No device rows", detail: emptyDetail, symbolName: "sensor.tag.radiowaves.forward")
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], alignment: .leading, spacing: 10) {
                    ForEach(devices) { device in
                        HomeAutomationDeviceCard(device: device, tint: device.online == false ? .red : store.appTheme.accentColor, appTheme: store.appTheme)
                    }
                }
            }
        }
    }

    private var locksContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Locks and Access", detail: "\(snapshot.doorLocks.count) lock rows", symbolName: "lock.fill")

            if snapshot.doorLocks.isEmpty {
                HomeAutomationEmptyState(title: "No locks published", detail: "No door lock rows are in the current Aspen Home bridge snapshot.", symbolName: "lock.slash.fill")
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], alignment: .leading, spacing: 10) {
                    ForEach(snapshot.doorLocks) { lock in
                        HomeAutomationLockCard(lock: lock, tint: lock.locked == false ? .yellow : store.appTheme.accentColor, appTheme: store.appTheme)
                    }
                }
            }
        }
    }

    private var routinesContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Routines", detail: "\(snapshot.routines.count) automation rows", symbolName: "switch.2")

            if snapshot.routines.isEmpty {
                HomeAutomationEmptyState(title: "No routines published", detail: "Alexa and other routine providers have not published automation rows yet. Alexa currently requires auth in the bridge.", symbolName: "switch.2")
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 10)], alignment: .leading, spacing: 10) {
                    ForEach(snapshot.routines) { routine in
                        HomeAutomationRoutineCard(routine: routine, tint: routine.enabled == false ? .secondary : store.appTheme.accentColor, appTheme: store.appTheme)
                    }
                }
            }
        }
    }

    private var eventsContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Bridge Events", detail: "\(snapshot.events.count) recent rows", symbolName: "list.bullet.rectangle")

            if snapshot.events.isEmpty {
                HomeAutomationEmptyState(title: "No events", detail: "No recent home automation events were found in the current bridge snapshot.", symbolName: "list.bullet.rectangle")
            } else {
                VStack(spacing: 9) {
                    ForEach(snapshot.events.prefix(24)) { event in
                        HomeAutomationEventRow(event: event, tint: eventColor(event))
                    }
                }
            }
        }
    }

    private var bridgeContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Bridge Status", detail: snapshot.sourceDetail, symbolName: "point.3.connected.trianglepath.dotted")

            VStack(spacing: 9) {
                HomeAutomationBridgeRow(label: "Readiness", value: snapshot.readinessLabel, symbolName: readinessSymbol, tint: readinessColor)
                HomeAutomationBridgeRow(label: "Bridge", value: AspenSecurityProviderRecord.titleize(snapshot.bridgeStatus ?? "Unavailable"), symbolName: "point.3.connected.trianglepath.dotted", tint: readinessColor)
                HomeAutomationBridgeRow(label: "Health", value: AspenSecurityProviderRecord.titleize(snapshot.healthStatus ?? "Unknown"), symbolName: "heart.text.square.fill", tint: store.appTheme.accentColor)
                HomeAutomationBridgeRow(label: "Mode", value: snapshot.modeLabel, symbolName: "slider.horizontal.3", tint: store.appTheme.accentColor)
                HomeAutomationBridgeRow(label: "Read Only", value: snapshot.readOnly == true ? "Yes" : "No", symbolName: snapshot.readOnly == true ? "eye.fill" : "bolt.shield.fill", tint: snapshot.readOnly == true ? .yellow : store.appTheme.accentColor)
                HomeAutomationBridgeRow(label: "Fake Data", value: snapshot.fakeDataAllowed == true ? "On" : "Off", symbolName: snapshot.fakeDataAllowed == true ? "xmark.shield.fill" : "checkmark.seal.fill", tint: snapshot.fakeDataAllowed == true ? .red : store.appTheme.accentColor)
                HomeAutomationBridgeRow(label: "Updated", value: snapshot.updatedAt ?? "Unknown", symbolName: "clock", tint: store.appTheme.accentColor)
                HomeAutomationBridgeRow(label: "Source", value: snapshot.sourcePath ?? snapshot.source.label, symbolName: "externaldrive.fill", tint: .secondary)
            }
            .padding(14)
            .background(panelBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(store.appTheme.panelStroke)
            }
        }
    }

    private var homeAutomationActions: [HomeAutomationAction] {
        var actions: [HomeAutomationAction] = []
        let rainChance = nextHours.map(\.precipitationProbability).max() ?? 0
        let maxTemp = forecast.dailyEntries().first?.temperatureMax ?? current.temperature

        if snapshot.readOnly == true {
            actions.append(.init(title: "Read-only bridge", detail: "Aspen Home Command Center will show automation readiness without sending device commands.", symbolName: "eye.fill", priority: .normal))
        }

        if snapshot.fakeDataAllowed == true {
            actions.append(.init(title: "Fake data blocked", detail: "Home automation should not be trusted until fake data is disabled.", symbolName: "xmark.shield.fill", priority: .high))
        }

        if let kasa = snapshot.providers.first(where: { $0.normalizedID == "kasatplink" }), kasa.isConnected {
            actions.append(.init(title: "Kasa local candidate", detail: kasa.note ?? "Kasa is connected through the local network bridge.", symbolName: "powerplug.fill", priority: .normal))
        }

        if snapshot.providers.contains(where: \.needsAuth) {
            actions.append(.init(title: "Provider auth needed", detail: "Alexa or Ring needs auth before routines and device rows can fully populate.", symbolName: "person.badge.key.fill", priority: .medium))
        }

        if rainChance >= 45 {
            actions.append(.init(title: "Rain routine watch", detail: "\(WeatherFormatters.rounded(rainChance))% rain risk; review outdoor plugs, cameras, porch lights, and window routines.", symbolName: "cloud.rain.fill", priority: .medium))
        } else {
            actions.append(.init(title: "Low rain automation risk", detail: "\(WeatherFormatters.rounded(rainChance))% max rain chance over the next 12 hours.", symbolName: "cloud.sun.fill", priority: .normal))
        }

        if maxTemp >= heatThreshold {
            actions.append(.init(title: "Heat routine watch", detail: "High near \(WeatherFormatters.rounded(maxTemp))\(store.unit.symbol); review fans, thermostats, and shade routines if available.", symbolName: "thermometer.sun.fill", priority: .medium))
        }

        return actions
    }

    private func sidebarValue(for category: AspenHomeAutomationCategory) -> String {
        switch category {
        case .overview: return snapshot.readinessLabel
        case .providers: return "\(snapshot.providers.count)"
        case .devices: return "\(snapshot.devices.count)"
        case .lights: return "\(snapshot.lightAndPlugDevices.count)"
        case .locks: return "\(snapshot.doorLocks.count)"
        case .routines: return "\(snapshot.routines.count)"
        case .events: return "\(snapshot.events.count)"
        case .bridge: return AspenSecurityProviderRecord.titleize(snapshot.bridgeStatus ?? "Missing")
        }
    }

    private func sidebarDetail(for category: AspenHomeAutomationCategory) -> String {
        switch category {
        case .overview: return snapshot.modeLabel
        case .providers: return "\(snapshot.connectedProviders.count) connected"
        case .devices: return "\(snapshot.onlineDeviceCount) online"
        case .lights: return "plugs / switches"
        case .locks: return "access"
        case .routines: return "rules"
        case .events: return "recent rows"
        case .bridge: return snapshot.source.label
        }
    }

    private var headerTitle: String {
        switch activeCategory {
        case .overview: return "Home Automation Command"
        case .providers: return "Provider Bridge"
        case .devices: return "Device Inventory"
        case .lights: return "Lights + Plugs"
        case .locks: return "Locks + Access"
        case .routines: return "Automation Routines"
        case .events: return "Home Events"
        case .bridge: return "Bridge Diagnostics"
        }
    }

    private var readinessSymbol: String {
        if snapshot.fakeDataAllowed == true { return "xmark.shield.fill" }
        if snapshot.source == .unavailable { return "externaldrive.badge.xmark" }
        if snapshot.readinessLabel == "Healthy" { return "checkmark.seal.fill" }
        if snapshot.readinessLabel == "Stale" { return "clock.badge.exclamationmark" }
        return "house.and.flag.fill"
    }

    private var readinessColor: Color {
        if snapshot.fakeDataAllowed == true { return .red }
        if snapshot.source == .unavailable { return .red }
        if snapshot.readinessLabel == "Healthy" { return store.appTheme.accentColor }
        if snapshot.readinessLabel == "Stale" { return .yellow }
        return .orange
    }

    private var heatThreshold: Double {
        store.unit == .fahrenheit ? 90 : 32
    }

    private var panelBackground: AnyShapeStyle {
        store.appTheme == .military ? AnyShapeStyle(Color.black.opacity(0.34)) : AnyShapeStyle(.regularMaterial)
    }

    private func color(for provider: AspenSecurityProviderRecord) -> Color {
        let key = provider.normalizedStatus
        if provider.isConnected { return store.appTheme.accentColor }
        if provider.needsAuth { return .yellow }
        if key.contains("invalid") || key.contains("rejected") || provider.error != nil { return .red }
        if !provider.isConfigured { return .secondary }
        return .orange
    }

    private func eventColor(_ event: AspenSecurityEventRecord) -> Color {
        let key = AspenSecurityProviderRecord.normalized("\(event.type ?? "") \(event.message) \(event.severity ?? "")")
        if key.contains("invalid") || key.contains("critical") || key.contains("rejected") { return .red }
        if key.contains("auth") || key.contains("warning") { return .yellow }
        return store.appTheme.accentColor
    }
}

private struct HomeAutomationSidebarRow: View {
    var category: AspenHomeAutomationCategory
    var value: String
    var detail: String
    var isSelected: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: category.symbolName)
                .foregroundStyle(isSelected ? .primary : .secondary)
                .frame(width: 16)

            VStack(alignment: .leading, spacing: 2) {
                Text(category.rawValue)
                    .lineLimit(1)

                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            Text(value)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .background(isSelected ? Color.secondary.opacity(0.22) : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct HomeAutomationBridgeChip: View {
    var title: String
    var symbolName: String
    var tint: Color

    var body: some View {
        Label(title, systemImage: symbolName)
            .font(.caption.weight(.bold))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(tint)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(tint.opacity(0.12), in: Capsule())
            .overlay {
                Capsule().stroke(tint.opacity(0.24))
            }
    }
}

private struct HomeAutomationStatusOrb: View {
    @EnvironmentObject private var store: WeatherStore

    var snapshot: AspenHomeAutomationSnapshot
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        let interval: TimeInterval = store.stabilityModeEnabled ? 60 : 12

        TimelineView(.periodic(from: .now, by: interval)) { timeline in
            let pulse = store.stabilityModeEnabled ? 0 : sin(timeline.date.timeIntervalSinceReferenceDate * 1.5) * 0.05

            ZStack {
                Circle()
                    .fill(tint.opacity(0.12))
                    .scaleEffect(1 + pulse)

                Circle()
                    .stroke(tint.opacity(0.22), lineWidth: 2)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(tint, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 5) {
                    Image(systemName: snapshot.fakeDataAllowed == true ? "xmark.shield.fill" : "house.and.flag.fill")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(tint)

                    Text(snapshot.readinessLabel.uppercased())
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)

                    Text("\(snapshot.connectedProviders.count)/\(max(snapshot.providers.count, 1))")
                        .font(appTheme == .military ? .headline.monospaced().weight(.bold) : .headline.weight(.bold))
                }
            }
        }
    }

    private var progress: CGFloat {
        guard !snapshot.providers.isEmpty else { return 0.12 }
        return CGFloat(snapshot.connectedProviders.count) / CGFloat(snapshot.providers.count)
    }
}

private struct HomeAutomationMetricTile: View {
    var title: String
    var value: String
    var detail: String
    var symbolName: String
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: symbolName)
                .foregroundStyle(tint)

            Text(value)
                .font(appTheme == .military ? .title3.monospaced().weight(.bold) : .title3.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.68)

            Text(title)
                .font(.caption.weight(.bold))
                .lineLimit(1)

            Text(detail)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
        }
        .padding(11)
        .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
        .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.18))
        }
    }
}

private struct HomeAutomationProviderCard: View {
    var provider: AspenSecurityProviderRecord
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: providerIcon)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(tint)
                    .frame(width: 22)

                VStack(alignment: .leading, spacing: 3) {
                    Text(provider.label)
                        .font(.callout.weight(.bold))
                        .lineLimit(1)

                    Text(provider.displayStatus)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(tint)
                        .lineLimit(1)
                }

                Spacer()
            }

            HStack(spacing: 10) {
                ProviderFact(label: "Devices", value: "\(provider.deviceCount)")
                ProviderFact(label: "Routines", value: "\(provider.routineCount)")
                ProviderFact(label: "Mode", value: provider.mode.map(AspenSecurityProviderRecord.titleize) ?? "--")
            }

            Text(provider.nextAction ?? provider.note ?? provider.error ?? "Provider row loaded.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)

            if let lastGoodAt = provider.lastGoodAt {
                Text(lastGoodAt)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 154, alignment: .topLeading)
        .background(Color.black.opacity(appTheme == .military ? 0.22 : 0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.22))
        }
    }

    private var providerIcon: String {
        let key = provider.normalizedID
        if key.contains("alexa") { return "homepod.fill" }
        if key.contains("ring") { return "bell.badge.fill" }
        if key.contains("kasa") || key.contains("tplink") { return "powerplug.fill" }
        if key.contains("tuya") { return "cloud.fill" }
        if key.contains("homeassistant") { return "server.rack" }
        if key.contains("dwello") { return "lock.fill" }
        if key.contains("google") { return "house.fill" }
        return "antenna.radiowaves.left.and.right"
    }
}

private struct ProviderFact: View {
    var label: String
    var value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.caption.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.65)

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct HomeAutomationDeviceCard: View {
    var device: AspenSecurityDeviceRecord
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: deviceIcon)
                    .foregroundStyle(tint)
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(device.name)
                        .font(.callout.weight(.semibold))
                        .lineLimit(1)

                    Text(AspenSecurityProviderRecord.titleize(device.provider))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()
            }

            Text(device.statusLabel)
                .font(.caption.weight(.bold))
                .foregroundStyle(tint)

            if let battery = device.battery {
                Text("Battery \(battery)%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(device.lastUpdated ?? device.type)
                .font(.caption2.monospaced())
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 126, alignment: .topLeading)
        .background(Color.black.opacity(appTheme == .military ? 0.22 : 0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.20))
        }
    }

    private var deviceIcon: String {
        let key = AspenSecurityProviderRecord.normalized(device.type + " " + device.name)
        if key.contains("light") || key.contains("bulb") { return "lightbulb.led.fill" }
        if key.contains("plug") || key.contains("outlet") { return "powerplug.fill" }
        if key.contains("switch") { return "switch.2" }
        if key.contains("lock") { return "lock.fill" }
        if key.contains("sensor") { return "sensor.tag.radiowaves.forward.fill" }
        return "sensor.tag.radiowaves.forward.fill"
    }
}

private struct HomeAutomationLockCard: View {
    var lock: AspenHomeDoorLockRecord
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Label(lock.name, systemImage: lock.locked == false ? "lock.open.fill" : "lock.fill")
                .font(.callout.weight(.semibold))
                .foregroundStyle(tint)
                .lineLimit(1)

            Text(lock.statusLabel)
                .font(.headline.weight(.bold))
                .lineLimit(1)

            Text(lock.provider.map(AspenSecurityProviderRecord.titleize) ?? "Unknown provider")
                .font(.caption)
                .foregroundStyle(.secondary)

            if let battery = lock.battery {
                Text("Battery \(battery)%")
                    .font(.caption2.monospaced())
                    .foregroundStyle(lock.isBatteryLow ? .yellow : .secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 126, alignment: .topLeading)
        .background(Color.black.opacity(appTheme == .military ? 0.22 : 0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.20))
        }
    }
}

private struct HomeAutomationRoutineCard: View {
    var routine: AspenHomeRoutineRecord
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Label(routine.name, systemImage: "switch.2")
                .font(.callout.weight(.semibold))
                .foregroundStyle(tint)
                .lineLimit(1)

            Text(routine.statusLabel)
                .font(.headline.weight(.bold))
                .lineLimit(1)

            Text(routine.provider.map(AspenSecurityProviderRecord.titleize) ?? "Unknown provider")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(routine.trigger ?? routine.lastRunAt ?? "No trigger detail")
                .font(.caption2.monospaced())
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 126, alignment: .topLeading)
        .background(Color.black.opacity(appTheme == .military ? 0.22 : 0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.20))
        }
    }
}

private struct HomeAutomationEventRow: View {
    var event: AspenSecurityEventRecord
    var tint: Color

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "waveform.path.ecg.rectangle")
                .foregroundStyle(tint)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(AspenSecurityProviderRecord.titleize(event.provider ?? "Home"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(tint)

                    Spacer()

                    Text(event.at ?? "")
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Text(AspenSecurityProviderRecord.titleize(event.type ?? "Event"))
                    .font(.callout.weight(.semibold))
                    .lineLimit(1)

                Text(event.message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(11)
        .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.18))
        }
    }
}

private struct HomeAutomationAction: Identifiable {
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

private struct HomeAutomationActionTile: View {
    var action: HomeAutomationAction
    var appTheme: AppDisplayTheme

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: action.symbolName)
                .foregroundStyle(priorityColor)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 4) {
                Text(action.title)
                    .font(.callout.weight(.semibold))
                    .lineLimit(1)

                Text(action.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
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

private struct HomeAutomationBridgeRow: View {
    var label: String
    var value: String
    var symbolName: String
    var tint: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbolName)
                .foregroundStyle(tint)
                .frame(width: 20)

            Text(label)
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .font(.caption.monospaced().weight(.semibold))
                .lineLimit(1)
                .truncationMode(.middle)
                .minimumScaleFactor(0.64)
        }
    }
}

private struct HomeAutomationEmptyState: View {
    var title: String
    var detail: String
    var symbolName: String

    var body: some View {
        VStack(spacing: 9) {
            Image(systemName: symbolName)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(.secondary)

            Text(title)
                .font(.headline.weight(.bold))

            Text(detail)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 180)
        .padding(18)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct SectionTitle: View {
    var title: String
    var detail: String
    var symbolName: String

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: symbolName)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.title3.weight(.bold))

                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }
}
