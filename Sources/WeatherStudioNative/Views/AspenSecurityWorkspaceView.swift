import AppKit
import SwiftUI

enum AspenSecurityPanel: String, CaseIterable, Identifiable {
    case overview
    case ring
    case network
    case weatherGuard
    case bridge

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: "Overview"
        case .ring: "Ring"
        case .network: "Network"
        case .weatherGuard: "Weather Guard"
        case .bridge: "Bridge"
        }
    }

    var detail: String {
        switch self {
        case .overview: "security score"
        case .ring: "camera + alerts"
        case .network: "sync evidence"
        case .weatherGuard: "forecast risk"
        case .bridge: "live core"
        }
    }

    var symbolName: String {
        switch self {
        case .overview: "lock.shield.fill"
        case .ring: "bell.badge.fill"
        case .network: "network.badge.shield.half.filled"
        case .weatherGuard: "cloud.bolt.rain.fill"
        case .bridge: "point.3.connected.trianglepath.dotted"
        }
    }
}

struct AspenSecurityWorkspaceView: View {
    @EnvironmentObject private var store: WeatherStore
    var forecast: ForecastResponse
    @Binding var selectedPanel: AspenSecurityPanel

    private var snapshot: AspenSecuritySnapshot {
        store.aspenSecuritySnapshot
    }

    private var networkSync: WeatherStudioNetworkSyncSnapshot {
        store.aspenNetworkSyncSnapshot
    }

    private var current: CurrentWeather {
        forecast.current
    }

    private var nextHours: [HourlyForecastEntry] {
        forecast.hourlyEntries(limit: 12)
    }

    private var severeAlerts: [WeatherAlertFeature] {
        store.weatherAlerts.filter(\.properties.isSevereRelevant)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                switch selectedPanel {
                case .overview:
                    securityHero
                case .ring:
                    ringIntegrationPanel
                case .network:
                    networkCommandSyncPanel
                case .weatherGuard:
                    weatherGuardPanel
                case .bridge:
                    bridgePanel
                }
            }
            .frame(maxWidth: 1240, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .top)
            .padding(18)
        }
        .task {
            if snapshot.status == "not checked" {
                await store.refreshAspenSecurity()
            }
            if !networkSync.hasEvidence {
                await store.refreshAspenNetworkSync()
            }
        }
    }

    private var securityHero: some View {
        HStack(alignment: .center, spacing: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    SecurityBadge(title: "Aspen Security", symbolName: "lock.shield.fill", appTheme: store.appTheme)
                    SecurityBadge(title: "Ring \(store.aspenRingSnapshot.readinessLabel)", symbolName: "bell.badge.fill", appTheme: store.appTheme)
                    SecurityBadge(title: snapshot.isLive ? "Live Core" : "Bridge Offline", symbolName: snapshot.isLive ? "checkmark.seal.fill" : "bolt.slash.fill", appTheme: store.appTheme)
                    SecurityBadge(title: store.selectedPlace.displayName, symbolName: "mappin.and.ellipse", appTheme: store.appTheme)
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("Weather + Security Command")
                        .font(.system(size: 38, weight: .heavy, design: store.appTheme == .military ? .monospaced : .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)

                    Text(heroDetail)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 136), spacing: 9)], alignment: .leading, spacing: 9) {
                    ForEach(heroMetrics) { metric in
                        SecurityMetricTile(metric: metric, appTheme: store.appTheme)
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        Task { await store.openAspenSecurityApp() }
                    } label: {
                        Label("Open Aspen Security App", systemImage: "app.connected.to.app.below.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(store.appTheme.accentColor)
                    .disabled(store.isOpeningAspenSecurityApp)

                    Button {
                        Task { await store.refreshAspenSecurity() }
                    } label: {
                        Label("Refresh Security Core", systemImage: "arrow.clockwise")
                    }
                    .disabled(store.isLoadingAspenSecurity)
                }
            }

            Spacer(minLength: 8)

            SecurityScoreDial(snapshot: snapshot, appTheme: store.appTheme)
                .frame(width: 188, height: 188)
        }
        .padding(20)
        .background(panelBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(store.appTheme.panelStroke)
        }
    }

    @ViewBuilder
    private var ringIntegrationPanel: some View {
        let ring = store.aspenRingSnapshot
        let statusColor = ringStatusColor(ring)

        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 16) {
                RingSignalScene(snapshot: ring, tint: statusColor, appTheme: store.appTheme)
                    .frame(width: 116, height: 116)

                VStack(alignment: .leading, spacing: 9) {
                    HStack(spacing: 8) {
                        RingStatusPill(title: ring.readinessLabel, symbolName: ring.readinessSymbol, tint: statusColor)
                        RingStatusPill(title: ring.modeLabel, symbolName: "eye.fill", tint: store.appTheme.accentColor)
                        RingStatusPill(title: ring.source.label, symbolName: ring.source == .liveCoreAPI ? "network" : "externaldrive.fill", tint: .secondary)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Ring Security Integration")
                            .font(.title2.weight(.bold))

                        Text(ring.readinessDetail)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Text(ring.sourceDetail)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer(minLength: 12)

                VStack(alignment: .trailing, spacing: 9) {
                    Button {
                        Task { await store.refreshAspenSecurity() }
                    } label: {
                        Label("Refresh Ring", systemImage: "arrow.clockwise")
                    }
                    .disabled(store.isLoadingAspenSecurity)

                    Button {
                        Task { await store.openAspenSecurityApp() }
                    } label: {
                        Label("Open Ring in Aspen", systemImage: "app.connected.to.app.below.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(statusColor)
                    .disabled(store.isOpeningAspenSecurityApp)
                }
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 134), spacing: 10)], alignment: .leading, spacing: 10) {
                RingSummaryTile(title: "Provider", value: ring.providerStatusTitle, symbolName: "bell.badge.fill", tint: statusColor, appTheme: store.appTheme)
                RingSummaryTile(title: "Devices", value: "\(ring.ringDevices.count)", symbolName: "sensor.tag.radiowaves.forward.fill", tint: store.appTheme.accentColor, appTheme: store.appTheme)
                RingSummaryTile(title: "Cameras", value: "\(ring.ringCameras.count)", symbolName: "video.fill", tint: store.appTheme.accentColor, appTheme: store.appTheme)
                RingSummaryTile(title: "Doorbells", value: "\(ring.doorbellCount)", symbolName: "video.doorbell.fill", tint: store.appTheme.accentColor, appTheme: store.appTheme)
                RingSummaryTile(title: "Sensors", value: "\(ring.sensorCount)", symbolName: "figure.walk.motion", tint: store.appTheme.accentColor, appTheme: store.appTheme)
                RingSummaryTile(title: "Low Battery", value: "\(ring.lowBatteryCount)", symbolName: "battery.25percent", tint: ring.lowBatteryCount > 0 ? .yellow : store.appTheme.accentColor, appTheme: store.appTheme)
            }

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    ringDevicePanel(ring: ring)
                        .frame(maxWidth: .infinity)
                    ringActivityPanel(ring: ring)
                        .frame(maxWidth: .infinity)
                }

                VStack(alignment: .leading, spacing: 12) {
                    ringDevicePanel(ring: ring)
                    ringActivityPanel(ring: ring)
                }
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 10)], alignment: .leading, spacing: 10) {
                ForEach(ringWeatherActions) { action in
                    SecurityActionTile(action: action, appTheme: store.appTheme)
                }
            }
        }
        .padding(16)
        .background(panelBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(statusColor.opacity(0.28))
        }
    }

    private var networkCommandSyncPanel: some View {
        let sync = networkSync
        let tint = networkSyncTint(sync)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 16) {
                NetworkSyncPulse(snapshot: sync, tint: tint, appTheme: store.appTheme)
                    .frame(width: 104, height: 104)

                VStack(alignment: .leading, spacing: 9) {
                    HStack(spacing: 8) {
                        RingStatusPill(title: sync.hasEvidence ? sync.securityPosture : "Not Published", symbolName: sync.hasEvidence ? "checkmark.seal.fill" : "square.and.arrow.down.fill", tint: tint)
                        RingStatusPill(title: sync.bridgeMode, symbolName: "arrow.left.arrow.right", tint: store.appTheme.accentColor)
                        RingStatusPill(title: sync.ownerWorkspace, symbolName: "network", tint: .secondary)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Network Command Sync")
                            .font(.title2.weight(.bold))

                        Text(sync.hasEvidence ? sync.securitySummary : "Aspen Home Command Center is ready to merge with Network, Security, Home, and Optimization once Aspen Command publishes the shared evidence file.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Text(sync.contractPath)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer(minLength: 12)

                VStack(alignment: .trailing, spacing: 9) {
                    Button {
                        Task { await store.refreshAspenNetworkSync() }
                    } label: {
                        Label("Refresh Network", systemImage: "arrow.clockwise")
                    }
                    .disabled(store.isLoadingAspenNetworkSync)

                    Button {
                        store.openAspenNetworkSyncContract()
                    } label: {
                        Label("Open Sync File", systemImage: "doc.text.magnifyingglass")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(tint)
                    .disabled(!sync.hasEvidence)
                }
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 142), spacing: 10)], alignment: .leading, spacing: 10) {
                NetworkSyncSummaryTile(title: "Security", value: sync.hasEvidence ? "\(sync.securityScore)/100" : "--", detail: sync.securityPosture, symbolName: "shield.lefthalf.filled.badge.checkmark", tint: tint, appTheme: store.appTheme)
                NetworkSyncSummaryTile(title: "Optimization", value: sync.hasEvidence ? "\(sync.optimizationScore)/100" : "--", detail: sync.optimizationPosture, symbolName: "slider.horizontal.3", tint: networkScoreTint(sync.optimizationScore, hasEvidence: sync.hasEvidence), appTheme: store.appTheme)
                NetworkSyncSummaryTile(title: "Signals", value: "\(sync.securitySignals.count)", detail: "Network evidence", symbolName: "waveform.path.ecg.rectangle", tint: store.appTheme.accentColor, appTheme: store.appTheme)
                NetworkSyncSummaryTile(title: "Destinations", value: "\(sync.destinations.count)", detail: sync.consumerWorkspaces.joined(separator: " + "), symbolName: "arrow.left.arrow.right", tint: store.appTheme.accentColor, appTheme: store.appTheme)
                NetworkSyncSummaryTile(title: "Updated", value: sync.hasEvidence ? networkUpdatedLabel(sync.generatedAt) : "Waiting", detail: sync.context, symbolName: "clock.arrow.circlepath", tint: tint, appTheme: store.appTheme)
            }

            Text(sync.boundary)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(tint.opacity(0.16))
                }

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    networkSignalList(sync: sync, tint: tint)
                        .frame(minWidth: 420, maxWidth: .infinity)
                    networkSupportColumn(sync: sync, tint: tint)
                        .frame(width: 360)
                }

                VStack(alignment: .leading, spacing: 12) {
                    networkSignalList(sync: sync, tint: tint)
                    networkSupportColumn(sync: sync, tint: tint)
                }
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 10)], alignment: .leading, spacing: 10) {
                ForEach(networkSyncActions(for: sync)) { action in
                    SecurityActionTile(action: action, appTheme: store.appTheme)
                }
            }
        }
        .padding(16)
        .background(panelBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.28))
        }
    }

    private func networkSignalList(sync: WeatherStudioNetworkSyncSnapshot, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Network Evidence", systemImage: "network.badge.shield.half.filled")
                .font(.callout.weight(.bold))

            if sync.securitySignals.isEmpty {
                SecurityEmptyState(
                    title: "No Network evidence published yet",
                    detail: "Open Aspen Command Network and publish the shared sync after a scan so Aspen Home Command Center can read Wi-Fi, Ethernet, Bluetooth, Z-Wave, VPN, AT&T, provider, and threat clues.",
                    symbolName: "network.slash"
                )
            } else {
                VStack(spacing: 8) {
                    ForEach(Array(sync.securitySignals.prefix(6))) { signal in
                        NetworkSyncSignalRow(signal: signal, tint: networkSignalTint(signal), appTheme: store.appTheme)
                    }
                }
            }
        }
        .padding(12)
        .background(Color.black.opacity(store.appTheme == .military ? 0.20 : 0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func networkSupportColumn(sync: WeatherStudioNetworkSyncSnapshot, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Bridge Boundaries", systemImage: "point.3.connected.trianglepath.dotted")
                .font(.callout.weight(.bold))

            VStack(spacing: 8) {
                ForEach(Array(sync.destinations.prefix(3))) { destination in
                    NetworkSyncMiniRow(
                        title: destination.title,
                        detail: "\(destination.status) · \(destination.detail)",
                        symbolName: destination.id == "aspen-weather-studio" ? "cloud.sun.rain.fill" : "app.connected.to.app.below.fill",
                        tint: tint,
                        appTheme: store.appTheme
                    )
                }
            }

            Divider()

            Label("Missing Control Tools", systemImage: "wrench.and.screwdriver.fill")
                .font(.callout.weight(.bold))

            VStack(spacing: 8) {
                ForEach(Array(sync.missingTools.prefix(3))) { gap in
                    NetworkSyncMiniRow(
                        title: gap.title,
                        detail: "\(gap.status) · \(gap.detail)",
                        symbolName: "exclamationmark.lock.fill",
                        tint: .yellow,
                        appTheme: store.appTheme
                    )
                }
            }
        }
        .padding(12)
        .background(Color.black.opacity(store.appTheme == .military ? 0.20 : 0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func ringDevicePanel(ring: AspenRingIntegrationSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Ring Devices", systemImage: "rectangle.grid.2x2.fill")
                .font(.callout.weight(.bold))

            if ring.ringDevices.isEmpty {
                SecurityEmptyState(
                    title: "No Ring devices in snapshot",
                    detail: ring.provider?.needsAuth == true
                        ? "Ring is present, but auth has to be completed before devices can appear."
                        : "Weather Studio is waiting for Aspen Security to publish Ring devices.",
                    symbolName: "bell.slash.fill"
                )
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 9)], alignment: .leading, spacing: 9) {
                    ForEach(Array(ring.ringDevices.prefix(6))) { device in
                        RingDeviceMiniCard(device: device, tint: device.isBatteryLow ? .yellow : ringStatusColor(ring), appTheme: store.appTheme)
                    }
                }
            }
        }
        .padding(12)
        .background(Color.black.opacity(store.appTheme == .military ? 0.20 : 0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func ringActivityPanel(ring: AspenRingIntegrationSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Ring Activity", systemImage: "list.bullet.rectangle.fill")
                .font(.callout.weight(.bold))

            if ring.ringAlerts.isEmpty && ring.ringEvents.isEmpty {
                SecurityEmptyState(
                    title: "No Ring activity in snapshot",
                    detail: "Alerts and events will appear here when Aspen Security receives Ring motion, ding, camera, or alarm activity.",
                    symbolName: "waveform.path.ecg.rectangle"
                )
            } else {
                VStack(spacing: 8) {
                    ForEach(Array(ring.ringAlerts.prefix(2))) { alert in
                        RingActivityRow(
                            title: alert.title,
                            detail: alert.detail,
                            footnote: alert.nextAction ?? alert.at ?? alert.severity,
                            symbolName: "exclamationmark.triangle.fill",
                            tint: alert.severity.lowercased().contains("critical") ? .red : .yellow
                        )
                    }

                    ForEach(Array(ring.ringEvents.prefix(4))) { event in
                        RingActivityRow(
                            title: AspenSecurityProviderRecord.titleize(event.type ?? "Ring Event"),
                            detail: event.message,
                            footnote: event.at ?? event.sourceFeed ?? "Security Live Core",
                            symbolName: "bell.and.waves.left.and.right.fill",
                            tint: store.appTheme.accentColor
                        )
                    }
                }
            }
        }
        .padding(12)
        .background(Color.black.opacity(store.appTheme == .military ? 0.20 : 0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var weatherGuardPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Weather Guard Overlay")
                        .font(.title3.weight(.bold))

                    Text("Uses the current forecast to shape Aspen Security posture.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    Task {
                        await store.loadAlertFeed()
                        await store.refreshAspenSecurity()
                    }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoadingAlerts || store.isLoadingAspenSecurity)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 10)], alignment: .leading, spacing: 10) {
                ForEach(guardActions) { action in
                    SecurityActionTile(action: action, appTheme: store.appTheme)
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

    private var bridgePanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Live Core Bridge")
                        .font(.title3.weight(.bold))

                    Text(store.aspenSecurityStatusText)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer()

                if store.isLoadingAspenSecurity {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            VStack(spacing: 9) {
                SecurityBridgeRow(label: "Status", value: snapshot.status.capitalized, symbolName: snapshot.isLive ? "checkmark.circle.fill" : "xmark.octagon.fill", appTheme: store.appTheme)
                SecurityBridgeRow(label: "Bridge", value: snapshot.bridgeStatus?.capitalized ?? "Unavailable", symbolName: "point.3.connected.trianglepath.dotted", appTheme: store.appTheme)
                SecurityBridgeRow(label: "API", value: snapshot.apiURL, symbolName: "network", appTheme: store.appTheme)
                SecurityBridgeRow(label: "Checked", value: checkedLabel, symbolName: "clock", appTheme: store.appTheme)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 9)], alignment: .leading, spacing: 9) {
                SecurityCountTile(title: "Providers", value: snapshot.providerCount, symbolName: "antenna.radiowaves.left.and.right", appTheme: store.appTheme)
                SecurityCountTile(title: "Devices", value: snapshot.deviceCount, symbolName: "sensor.tag.radiowaves.forward.fill", appTheme: store.appTheme)
                SecurityCountTile(title: "Cameras", value: snapshot.cameraCount, symbolName: "video.fill", appTheme: store.appTheme)
                SecurityCountTile(title: "Events", value: snapshot.eventCount, symbolName: "list.bullet.rectangle", appTheme: store.appTheme)
                SecurityCountTile(title: "Alerts", value: snapshot.alertCount, symbolName: "bell.badge.fill", appTheme: store.appTheme)
                SecurityCountTile(title: "Rules", value: snapshot.ruleCount, symbolName: "slider.horizontal.3", appTheme: store.appTheme)
            }

            VStack(alignment: .leading, spacing: 6) {
                Label("Next Action", systemImage: "arrow.up.forward.circle.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(store.appTheme.accentColor)

                Text(snapshot.nextAction)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.black.opacity(store.appTheme == .military ? 0.20 : 0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            AspenCommandAccessCard(
                result: store.aspenCommandLaunchResult,
                isOpening: store.isOpeningAspenSecurityApp,
                appTheme: store.appTheme
            )

            HStack {
                Button {
                    Task { await store.openAspenSecurityApp() }
                } label: {
                    Label("Open Aspen Security", systemImage: "app.connected.to.app.below.fill")
                }
                .disabled(store.isOpeningAspenSecurityApp)

                Spacer()

                Button {
                    openHealthEndpoint()
                } label: {
                    Label("Open Health", systemImage: "safari")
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

    private var heroDetail: String {
        if snapshot.isLive {
            return "Aspen Security Live Core is connected. Aspen Home Command Center is now using forecast risk as a security context layer."
        }

        return "Aspen Security Live Core is not running on localhost. Aspen Home Command Center is ready to merge once the Aspen Security bridge starts."
    }

    private var heroMetrics: [SecurityMetric] {
        [
            SecurityMetric(title: "Security", value: snapshot.score.map(String.init) ?? "--", detail: snapshot.status.capitalized, symbolName: "lock.shield.fill"),
            SecurityMetric(title: "Network", value: networkSync.hasEvidence ? "\(networkSync.securityScore)" : "Pending", detail: networkSync.hasEvidence ? networkSync.securityPosture : "Sync not published", symbolName: "network.badge.shield.half.filled"),
            SecurityMetric(title: "Ring", value: store.aspenRingSnapshot.readinessLabel, detail: store.aspenRingSnapshot.providerStatusTitle, symbolName: "bell.badge.fill"),
            SecurityMetric(title: "Weather Risk", value: weatherRiskLabel, detail: conditionDetail, symbolName: forecast.currentCondition.symbolName),
            SecurityMetric(title: "Alerts", value: severeAlerts.isEmpty ? "Clear" : "\(severeAlerts.count)", detail: severeAlerts.first?.properties.event ?? "No severe alert", symbolName: severeAlerts.isEmpty ? "checkmark.shield.fill" : "exclamationmark.triangle.fill"),
            SecurityMetric(title: "Bridge", value: snapshot.bridgeStatus?.capitalized ?? "Offline", detail: snapshot.apiURL, symbolName: "network")
        ]
    }

    private var guardActions: [SecurityAction] {
        var actions: [SecurityAction] = []
        let rainChance = nextHours.map(\.precipitationProbability).max() ?? 0
        let stormHour = nextHours.first { $0.condition.theme == .storm }

        if snapshot.isLive {
            actions.append(SecurityAction(title: "Live security bridge", detail: "Aspen Home Command Center can read Aspen Security health from \(snapshot.apiURL).", symbolName: "checkmark.seal.fill", priority: .normal))
        } else {
            actions.append(SecurityAction(title: "Start Aspen Security core", detail: "The local API is offline. Start Aspen Security Live Core, then refresh this panel.", symbolName: "bolt.slash.fill", priority: .high))
        }

        let ring = store.aspenRingSnapshot
        if ring.provider?.isConnected == true {
            actions.append(SecurityAction(title: "Ring monitoring ready", detail: "\(ring.ringCameras.count) cameras and \(ring.ringDevices.count) Ring devices are available for security context.", symbolName: "bell.and.waves.left.and.right.fill", priority: .normal))
        } else if ring.provider?.needsAuth == true {
            actions.append(SecurityAction(title: "Ring auth required", detail: "Open Aspen Security, connect Ring, finish 2FA, then refresh Aspen Home Command Center.", symbolName: "person.badge.key.fill", priority: .high))
        } else {
            actions.append(SecurityAction(title: "Ring not live yet", detail: ring.readinessDetail, symbolName: "bell.slash.fill", priority: .medium))
        }

        if let activeAlert = severeAlerts.first {
            actions.append(SecurityAction(title: "Severe weather posture", detail: activeAlert.properties.headline ?? activeAlert.properties.event, symbolName: "exclamationmark.triangle.fill", priority: .high))
        } else {
            actions.append(SecurityAction(title: "No severe warning", detail: store.alertStatusText, symbolName: "checkmark.shield.fill", priority: .normal))
        }

        if let stormHour {
            actions.append(SecurityAction(title: "Storm watch", detail: "\(stormHour.condition.title) near \(WeatherFormatters.hourLabel(fromDateTime: stormHour.time)); keep exterior cameras and alerts visible.", symbolName: "cloud.bolt.rain.fill", priority: .high))
        } else if rainChance >= 45 {
            actions.append(SecurityAction(title: "Rain visibility watch", detail: "\(WeatherFormatters.rounded(rainChance))% rain risk can reduce camera visibility.", symbolName: "cloud.rain.fill", priority: .medium))
        } else {
            actions.append(SecurityAction(title: "Camera visibility normal", detail: "\(WeatherFormatters.rounded(rainChance))% max rain risk over the next 12 hours.", symbolName: "video.fill", priority: .normal))
        }

        if current.windGusts >= windGustThreshold {
            actions.append(SecurityAction(title: "Wind motion noise", detail: "Gusts near \(WeatherFormatters.rounded(current.windGusts)) \(store.unit.windDisplayUnit) may trigger exterior motion events.", symbolName: "wind", priority: .medium))
        } else {
            actions.append(SecurityAction(title: "Motion noise low", detail: "Gusts \(WeatherFormatters.rounded(current.windGusts)) \(store.unit.windDisplayUnit).", symbolName: "sensor.tag.radiowaves.forward.fill", priority: .normal))
        }

        actions.append(SecurityAction(title: "Weather warning popups", detail: "Emergency weather warnings already pop in Aspen Home Command Center and can inform Guard posture.", symbolName: "bell.badge.fill", priority: severeAlerts.isEmpty ? .normal : .high))

        return actions
    }

    private var ringWeatherActions: [SecurityAction] {
        var actions: [SecurityAction] = []
        let ring = store.aspenRingSnapshot
        let rainChance = nextHours.map(\.precipitationProbability).max() ?? 0

        if ring.provider?.needsAuth == true {
            actions.append(SecurityAction(title: "Finish Ring login", detail: ring.readinessDetail, symbolName: "person.badge.key.fill", priority: .high))
        } else if ring.provider?.isConnected == true {
            actions.append(SecurityAction(title: "Monitoring-only Ring feed", detail: "Aspen Home Command Center treats Ring as camera, ding, motion, and alarm signals; control actions stay guarded in Aspen Security.", symbolName: "eye.fill", priority: .normal))
        } else {
            actions.append(SecurityAction(title: "Connect Ring provider", detail: "Ring is not live in the Aspen Security snapshot yet.", symbolName: "wrench.and.screwdriver.fill", priority: .medium))
        }

        if !severeAlerts.isEmpty {
            actions.append(SecurityAction(title: "Pin Ring events during warning", detail: "Severe weather is active; keep exterior camera and motion activity visible while warning popups are active.", symbolName: "exclamationmark.triangle.fill", priority: .high))
        }

        if rainChance >= 45 {
            actions.append(SecurityAction(title: "Rain camera visibility", detail: "\(WeatherFormatters.rounded(rainChance))% rain risk can make Ring camera snapshots noisy or dim.", symbolName: "cloud.rain.fill", priority: .medium))
        }

        if current.windGusts >= windGustThreshold {
            actions.append(SecurityAction(title: "Wind motion noise", detail: "Gusts near \(WeatherFormatters.rounded(current.windGusts)) \(store.unit.windDisplayUnit) can cause false Ring motion events.", symbolName: "wind", priority: .medium))
        }

        if ring.lowBatteryCount > 0 {
            actions.append(SecurityAction(title: "Ring battery check", detail: "\(ring.lowBatteryCount) Ring device\(ring.lowBatteryCount == 1 ? "" : "s") below the battery threshold.", symbolName: "battery.25percent", priority: .medium))
        }

        return actions
    }

    private func networkSyncActions(for sync: WeatherStudioNetworkSyncSnapshot) -> [SecurityAction] {
        var actions: [SecurityAction] = []

        if !sync.hasEvidence {
            actions.append(SecurityAction(
                title: "Publish Network sync",
                detail: "Open Aspen Command Network, run or review discovery, then publish the shared Security + Optimization sync file.",
                symbolName: "square.and.arrow.down.fill",
                priority: .high
            ))
            actions.append(SecurityAction(
                title: "Control stays disabled",
                detail: "Aspen Home Command Center will not claim router, AT&T, device, Bluetooth, or Z-Wave control until Aspen Command exposes a real provider path.",
                symbolName: "exclamationmark.lock.fill",
                priority: .medium
            ))
            return actions
        }

        if sync.context.lowercased().contains("fallback") {
            actions.append(SecurityAction(
                title: "Publish full shared sync",
                detail: "Aspen Home Command Center is reading the older optimization bridge. Open Aspen Command Network to publish the newer Security + Optimization contract.",
                symbolName: "square.and.arrow.down.fill",
                priority: .medium
            ))
        }

        actions.append(SecurityAction(
            title: "Aspen Home merged",
            detail: "Weather, Security, Ring, Home, Network, VPN, provider, Bluetooth, Z-Wave, and Optimization context now share one evidence view.",
            symbolName: "arrow.triangle.merge",
            priority: .normal
        ))

        if sync.securityScore < 65 {
            actions.append(SecurityAction(
                title: "Review network trust",
                detail: sync.securitySummary,
                symbolName: "person.crop.circle.badge.exclamationmark.fill",
                priority: .high
            ))
        } else {
            actions.append(SecurityAction(
                title: "Security posture usable",
                detail: sync.securitySummary,
                symbolName: "checkmark.shield.fill",
                priority: .normal
            ))
        }

        if sync.optimizationScore < 65 {
            actions.append(SecurityAction(
                title: "Network before Mac tuning",
                detail: sync.optimizationSummary,
                symbolName: "slider.horizontal.3",
                priority: .medium
            ))
        }

        if let providerSignal = sync.securitySignals.first(where: { $0.id == "provider-health" && !$0.status.lowercased().contains("quiet") }) {
            actions.append(SecurityAction(
                title: "Provider health watch",
                detail: providerSignal.securityImpact,
                symbolName: "cloud.bolt.rain.fill",
                priority: .medium
            ))
        }

        if !sync.missingTools.isEmpty {
            actions.append(SecurityAction(
                title: "Control tools still gated",
                detail: "Aspen Home Command Center can explain the missing tools, but control actions remain locked until Aspen Command adds those connectors.",
                symbolName: "wrench.and.screwdriver.fill",
                priority: .medium
            ))
        }

        return Array(actions.prefix(5))
    }

    private func networkSyncTint(_ sync: WeatherStudioNetworkSyncSnapshot) -> Color {
        networkScoreTint(sync.securityScore, hasEvidence: sync.hasEvidence)
    }

    private func networkScoreTint(_ score: Int, hasEvidence: Bool) -> Color {
        guard hasEvidence else { return .yellow }
        if score >= 85 { return store.appTheme.accentColor }
        if score >= 65 { return .blue }
        if score >= 40 { return .yellow }
        return .red
    }

    private func networkSignalTint(_ signal: WeatherStudioNetworkSecuritySignal) -> Color {
        let status = signal.status.lowercased()
        if status.contains("clear") || status.contains("organized") || status.contains("visible") || status.contains("quiet") {
            return store.appTheme.accentColor
        }
        if status.contains("review") || status.contains("manual") || status.contains("issue") || status.contains("watch") {
            return .yellow
        }
        return .blue
    }

    private func networkUpdatedLabel(_ date: Date) -> String {
        let seconds = max(0, Int(Date().timeIntervalSince(date)))
        if seconds < 60 { return "\(seconds)s ago" }
        if seconds < 3600 { return "\(seconds / 60)m ago" }
        if seconds < 86_400 { return "\(seconds / 3600)h ago" }
        return "\(seconds / 86_400)d ago"
    }

    private var checkedLabel: String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: snapshot.checkedAt)
    }

    private var weatherRiskLabel: String {
        if !severeAlerts.isEmpty { return "High" }
        if nextHours.contains(where: { $0.condition.theme == .storm }) { return "Storm" }
        if current.windGusts >= windGustThreshold { return "Wind" }
        if (nextHours.map(\.precipitationProbability).max() ?? 0) >= 45 { return "Rain" }
        return "Low"
    }

    private var conditionDetail: String {
        "Feels \(WeatherFormatters.rounded(current.apparentTemperature))\(store.unit.symbol) · \(forecast.currentCondition.title)"
    }

    private var windGustThreshold: Double {
        store.unit == .fahrenheit ? 30 : 48
    }

    private var panelBackground: AnyShapeStyle {
        store.appTheme == .military ? AnyShapeStyle(Color.black.opacity(0.34)) : AnyShapeStyle(.regularMaterial)
    }

    private func ringStatusColor(_ ring: AspenRingIntegrationSnapshot) -> Color {
        if ring.source == .unavailable { return .red }
        if ring.provider?.isConnected == true { return store.appTheme.accentColor }
        if ring.provider?.needsAuth == true { return .yellow }
        if ring.provider == nil { return .secondary }
        return .orange
    }

    private func openHealthEndpoint() {
        guard let url = URL(string: "\(snapshot.apiURL)/security/health") else { return }
        NSWorkspace.shared.open(url)
    }
}

private struct SecurityMetric: Identifiable {
    var id: String { title }
    var title: String
    var value: String
    var detail: String
    var symbolName: String
}

private struct SecurityAction: Identifiable {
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

private struct SecurityBadge: View {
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

private struct RingStatusPill: View {
    var title: String
    var symbolName: String
    var tint: Color

    var body: some View {
        Label(title, systemImage: symbolName)
            .font(.caption.weight(.bold))
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .foregroundStyle(tint)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(tint.opacity(0.12), in: Capsule())
            .overlay {
                Capsule().stroke(tint.opacity(0.24))
            }
    }
}

private struct NetworkSyncPulse: View {
    @EnvironmentObject private var store: WeatherStore

    var snapshot: WeatherStudioNetworkSyncSnapshot
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        let interval: TimeInterval = store.stabilityModeEnabled ? 60 : 12

        TimelineView(.periodic(from: .now, by: interval)) { timeline in
            let pulse = store.stabilityModeEnabled ? 0 : (snapshot.hasEvidence ? sin(timeline.date.timeIntervalSinceReferenceDate * 1.8) * 0.07 : 0)

            ZStack {
                ForEach(0..<3, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(tint.opacity(0.22 - Double(index) * 0.04), lineWidth: 2)
                        .scaleEffect(0.62 + Double(index) * 0.18 + pulse)
                }

                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(tint.opacity(snapshot.hasEvidence ? 0.16 : 0.09))
                    .frame(width: 66, height: 66)
                    .overlay {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(tint.opacity(0.28), lineWidth: 1)
                    }

                Image(systemName: snapshot.hasEvidence ? "network.badge.shield.half.filled" : "network.slash")
                    .symbolRenderingMode(.hierarchical)
                    .font(.system(size: 31, weight: .bold))
                    .foregroundStyle(tint)

                Text(snapshot.hasEvidence ? "\(snapshot.securityScore)" : "--")
                    .font(.caption2.weight(.black))
                    .foregroundStyle(tint)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(appTheme == .military ? 0.42 : 0.15), in: Capsule())
                    .offset(x: 31, y: -31)
            }
        }
    }
}

private struct NetworkSyncSummaryTile: View {
    var title: String
    var value: String
    var detail: String
    var symbolName: String
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: symbolName)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(tint)

            Text(value)
                .font(appTheme == .military ? .headline.monospaced().weight(.bold) : .headline.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.62)

            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Text(detail)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 106, alignment: .topLeading)
        .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.18))
        }
    }
}

private struct NetworkSyncSignalRow: View {
    var signal: WeatherStudioNetworkSecuritySignal
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbolName)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(tint)
                .frame(width: 28, height: 28)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 7, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 7) {
                    Text(signal.title)
                        .font(.caption.weight(.bold))
                        .lineLimit(1)

                    Text(signal.status.uppercased())
                        .font(.caption2.weight(.black))
                        .foregroundStyle(tint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }

                Text(signal.securityImpact)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                Text(signal.detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 6)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(appTheme == .military ? 0.13 : 0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(tint)
                .frame(width: 2)
        }
    }

    private var symbolName: String {
        switch signal.id {
        case "network-threats": return "shield.lefthalf.filled.badge.checkmark"
        case "device-intake": return "rectangle.stack.badge.person.crop"
        case "gateway-att": return "wifi.router.fill"
        case "wireless-device-discovery": return "dot.radiowaves.left.and.right"
        case "vpn-route": return "lock.laptopcomputer"
        case "provider-health": return "cloud.bolt.rain.fill"
        default: return "network"
        }
    }
}

private struct NetworkSyncMiniRow: View {
    var title: String
    var detail: String
    var symbolName: String
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: symbolName)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(tint)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.caption.weight(.bold))
                    .lineLimit(1)

                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }

            Spacer(minLength: 6)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(appTheme == .military ? 0.12 : 0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.16))
        }
    }
}

private struct RingSignalScene: View {
    @EnvironmentObject private var store: WeatherStore

    var snapshot: AspenRingIntegrationSnapshot
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        let interval: TimeInterval = store.stabilityModeEnabled ? 60 : 12

        TimelineView(.periodic(from: .now, by: interval)) { timeline in
            let phase = timeline.date.timeIntervalSinceReferenceDate
            let pulse = store.stabilityModeEnabled ? 0 : (snapshot.provider?.isConnected == true ? sin(phase * 2.2) * 0.08 : sin(phase * 1.2) * 0.04)

            ZStack {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .stroke(tint.opacity(0.24 - Double(index) * 0.05), lineWidth: 2)
                        .scaleEffect(0.64 + Double(index) * 0.20 + pulse)
                }

                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(tint.opacity(0.12))
                    .frame(width: 70, height: 70)
                    .overlay {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(tint.opacity(0.28), lineWidth: 1)
                    }

                Image(systemName: snapshot.readinessSymbol)
                    .font(.system(size: 32, weight: .bold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(tint)

                if snapshot.provider?.needsAuth == true {
                    Image(systemName: "key.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.yellow)
                        .padding(7)
                        .background(Color.black.opacity(appTheme == .military ? 0.42 : 0.16), in: Circle())
                        .offset(x: 34, y: -34)
                }
            }
        }
    }
}

private struct RingSummaryTile: View {
    var title: String
    var value: String
    var symbolName: String
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: symbolName)
                .foregroundStyle(tint)

            Text(value)
                .font(appTheme == .military ? .headline.monospaced().weight(.bold) : .headline.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.62)

            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 82, alignment: .topLeading)
        .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.18))
        }
    }
}

private struct RingDeviceMiniCard: View {
    var device: AspenSecurityDeviceRecord
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 9) {
                Image(systemName: deviceIcon)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(tint)
                    .frame(width: 22)

                VStack(alignment: .leading, spacing: 2) {
                    Text(device.name)
                        .font(.callout.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)

                    Text(AspenSecurityProviderRecord.titleize(device.type))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                Circle()
                    .fill(device.online == false ? .red : tint)
                    .frame(width: 8, height: 8)
                    .padding(.top, 4)
            }

            HStack(spacing: 8) {
                RingDeviceFact(label: "Status", value: device.statusLabel)

                if let battery = device.battery {
                    RingDeviceFact(label: "Battery", value: "\(battery)%")
                }

                if let signal = device.signalStrength {
                    RingDeviceFact(label: "Signal", value: "\(signal)")
                }
            }

            if let activity = device.lastMotionAt ?? device.lastDingAt ?? device.lastUpdated {
                Text(activity)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, minHeight: 114, alignment: .topLeading)
        .background(Color.black.opacity(appTheme == .military ? 0.22 : 0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(device.isBatteryLow ? 0.38 : 0.18))
        }
    }

    private var deviceIcon: String {
        let key = AspenSecurityProviderRecord.normalized(device.type + " " + device.name)
        if key.contains("doorbell") { return "video.doorbell.fill" }
        if key.contains("camera") || key.contains("cam") { return "video.fill" }
        if key.contains("motion") { return "figure.walk.motion" }
        if key.contains("contact") { return "sensor.tag.radiowaves.forward.fill" }
        if key.contains("keypad") { return "rectangle.and.hand.point.up.left.filled" }
        if key.contains("chime") { return "bell.fill" }
        return "bell.badge.fill"
    }
}

private struct RingDeviceFact: View {
    var label: String
    var value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.caption.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct RingActivityRow: View {
    var title: String
    var detail: String
    var footnote: String
    var symbolName: String
    var tint: Color

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: symbolName)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(tint)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.caption.weight(.bold))
                    .lineLimit(1)

                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                Text(footnote)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.18))
        }
    }
}

private struct SecurityEmptyState: View {
    var title: String
    var detail: String
    var symbolName: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbolName)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(.secondary)

            Text(title)
                .font(.callout.weight(.semibold))
                .multilineTextAlignment(.center)

            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 132)
        .padding(14)
    }
}

private struct SecurityMetricTile: View {
    var metric: SecurityMetric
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
                    .minimumScaleFactor(0.70)
            }
        }
        .padding(10)
        .frame(minHeight: 76, alignment: .topLeading)
        .background(Color.black.opacity(appTheme == .military ? 0.22 : 0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.accentColor.opacity(appTheme == .military ? 0.22 : 0.10))
        }
    }
}

private struct SecurityScoreDial: View {
    @EnvironmentObject private var store: WeatherStore

    var snapshot: AspenSecuritySnapshot
    var appTheme: AppDisplayTheme

    private var score: Int {
        snapshot.score ?? 0
    }

    private var scoreColor: Color {
        guard snapshot.isLive else { return .secondary }
        if score >= 70 { return appTheme.accentColor }
        if score >= 35 { return .yellow }
        return .red
    }

    var body: some View {
        let interval: TimeInterval = store.stabilityModeEnabled ? 60 : 12

        TimelineView(.periodic(from: .now, by: interval)) { timeline in
            let pulse = store.stabilityModeEnabled ? 0 : (snapshot.isLive ? sin(timeline.date.timeIntervalSinceReferenceDate * 1.7) * 0.04 : 0)

            ZStack {
                Circle()
                    .fill(scoreColor.opacity(snapshot.isLive ? 0.18 : 0.08))
                    .scaleEffect(1 + pulse)

                Circle()
                    .trim(from: 0, to: snapshot.isLive ? CGFloat(score) / 100 : 0.18)
                    .stroke(scoreColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))

                Circle()
                    .stroke(scoreColor.opacity(0.20), lineWidth: 2)

                VStack(spacing: 7) {
                    Image(systemName: snapshot.isLive ? "lock.shield.fill" : "lock.slash.fill")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(scoreColor)

                    Text(snapshot.score.map(String.init) ?? "--")
                        .font(.system(size: 42, weight: .heavy, design: appTheme == .military ? .monospaced : .rounded))
                        .contentTransition(.numericText())

                    Text(snapshot.isLive ? "SECURITY" : "OFFLINE")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct SecurityActionTile: View {
    var action: SecurityAction
    var appTheme: AppDisplayTheme

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: action.symbolName)
                .symbolRenderingMode(.hierarchical)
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

private struct SecurityBridgeRow: View {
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
                .minimumScaleFactor(0.62)
        }
        .font(.caption)
    }
}

private struct SecurityCountTile: View {
    var title: String
    var value: Int?
    var symbolName: String
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: symbolName)
                .foregroundStyle(appTheme.accentColor)

            Text(value.map(String.init) ?? "--")
                .font(appTheme == .military ? .title3.monospaced().weight(.bold) : .title3.weight(.bold))
                .lineLimit(1)

            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 86, alignment: .topLeading)
        .background(Color.black.opacity(appTheme == .military ? 0.22 : 0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.panelStroke)
        }
    }
}

private struct AspenCommandAccessCard: View {
    var result: AspenCommandLaunchResult
    var isOpening: Bool
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: iconName)
                    .foregroundStyle(statusColor)
                    .frame(width: 18)

                VStack(alignment: .leading, spacing: 2) {
                    Text(isOpening ? "Opening Aspen Security" : result.title)
                        .font(.callout.weight(.semibold))
                        .lineLimit(1)

                    Text(isOpening ? "Launching Aspen Command and writing route request..." : result.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                if isOpening {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            if let appPath = result.appPath {
                AccessPathRow(label: "App", value: appPath, appTheme: appTheme)
            }

            if let handoffPath = result.handoffPath {
                AccessPathRow(label: "Handoff", value: handoffPath, appTheme: appTheme)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(statusColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(statusColor.opacity(0.22))
        }
    }

    private var iconName: String {
        switch result.status {
        case .idle: return "app.connected.to.app.below.fill"
        case .launched: return "checkmark.seal.fill"
        case .appMissing: return "questionmark.app.fill"
        case .failed: return "xmark.octagon.fill"
        }
    }

    private var statusColor: Color {
        switch result.status {
        case .idle: return appTheme.accentColor
        case .launched: return appTheme.accentColor
        case .appMissing: return .yellow
        case .failed: return .red
        }
    }
}

private struct AccessPathRow: View {
    var label: String
    var value: String
    var appTheme: AppDisplayTheme

    var body: some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.caption2.weight(.bold))
                .foregroundStyle(appTheme.accentColor)
                .frame(width: 48, alignment: .leading)

            Text(value)
                .font(.caption2.monospaced())
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }
}
