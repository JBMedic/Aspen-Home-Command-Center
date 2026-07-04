import SwiftUI

struct AppWorkspaceSidebarView: View {
    @EnvironmentObject private var store: WeatherStore
    @Binding var selectedSection: WeatherWorkspaceSection

    private var workspaceGroups: [AppWorkspaceGroup] {
        [
            .init(title: "Operations", workspaces: [commandOverviewWorkspace, weatherWorkspace, plannerWorkspace]),
            .init(title: "Home Systems", workspaces: [homeWorkspace, securityWorkspace]),
            .init(title: "Account", workspaces: [profileWorkspace])
        ]
    }

    private var workspaceCount: Int {
        workspaceGroups.flatMap(\.workspaces).count
    }

    private var severeAlertCount: Int {
        store.weatherAlerts.filter(\.properties.isSevereRelevant).count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            sidebarHeader

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(workspaceGroups) { group in
                        AppWorkspaceGroupView(
                            group: group,
                            selectedSection: selectedSection,
                            select: { selectedSection = $0 }
                        )
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 16)
            }

            AppSidebarLocationStrip()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(sidebarBackground)
    }

    private var sidebarHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 11) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.headline.weight(.heavy))
                    .foregroundStyle(store.appTheme.accentColor)
                    .frame(width: 34, height: 34)
                    .background(store.appTheme.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Workspaces")
                        .font(.headline.weight(.heavy))
                        .lineLimit(1)

                    Text("Aspen Home Command Center")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                Button {
                    selectedSection = .cities
                } label: {
                    Image(systemName: "plus")
                        .font(.callout.weight(.heavy))
                        .frame(width: 30, height: 30)
                        .background(store.appTheme.accentColor.opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .foregroundStyle(store.appTheme.accentColor)
                }
                .buttonStyle(.plain)
                .help("Add or manage city areas")
            }

            HStack {
                Text("Workspace Directory")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                Spacer()

                Text("\(workspaceCount)")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }

    private var sidebarBackground: some View {
        ZStack {
            Color.black.opacity(store.appTheme == .military ? 0.66 : 0.05)

            LinearGradient(
                colors: [
                    store.appTheme.accentColor.opacity(store.appTheme == .military ? 0.12 : 0.06),
                    Color.clear,
                    Color.primary.opacity(store.appTheme == .military ? 0.06 : 0.015)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .background(.bar)
    }

    private var commandOverviewWorkspace: AppWorkspaceItem {
        AppWorkspaceItem(
            section: .workspaces,
            title: "Command Overview",
            detail: "Daily command status",
            status: severeAlertCount == 0 ? "Ready" : "Watch",
            metric: severeAlertCount == 0 ? "clear" : "\(severeAlertCount)",
            symbolName: "square.grid.2x2.fill",
            tint: severeAlertCount == 0 ? store.appTheme.accentColor : .orange
        )
    }

    private var weatherWorkspace: AppWorkspaceItem {
        let condition = store.forecast?.currentCondition.title ?? "Forecast loading"
        let rainChance = store.forecast?.hourlyEntries(limit: 8).map(\.precipitationProbability).max() ?? 0

        return AppWorkspaceItem(
            section: .overview,
            title: "Weather",
            detail: "\(store.selectedPlace.displayName), \(condition)",
            status: store.forecast == nil ? "Loading" : "Live",
            metric: "rain \(WeatherFormatters.rounded(rainChance))%",
            symbolName: "cloud.sun.fill",
            tint: store.forecast?.currentCondition.theme.accentColor ?? .cyan
        )
    }

    private var plannerWorkspace: AppWorkspaceItem {
        let activeAlarms = store.weatherAlarms.filter(\.isEnabled).count

        return AppWorkspaceItem(
            section: .planner,
            title: "Planner",
            detail: "Calendar, email, tasks",
            status: activeAlarms == 0 ? "Setup" : "Armed",
            metric: "\(activeAlarms) alarms",
            symbolName: "calendar.badge.clock",
            tint: .orange
        )
    }

    private var homeWorkspace: AppWorkspaceItem {
        let snapshot = store.homeAutomationSnapshot
        let deviceCount = snapshot.devices.count
        let needsReview = snapshot.source == .notChecked || snapshot.source == .unavailable || snapshot.fakeDataAllowed == true

        return AppWorkspaceItem(
            section: .homeAutomation,
            title: "Home Automation",
            detail: deviceCount == 0 ? "Bridge and devices" : "\(snapshot.onlineDeviceCount)/\(deviceCount) devices online",
            status: snapshot.readinessLabel,
            metric: "\(snapshot.routines.count) routines",
            symbolName: "house.and.flag.fill",
            tint: needsReview ? .orange : .green
        )
    }

    private var securityWorkspace: AppWorkspaceItem {
        let ringNeedsAuth = store.aspenRingSnapshot.provider?.needsAuth == true
        let needsReview = ringNeedsAuth || !store.aspenSecuritySnapshot.isLive

        return AppWorkspaceItem(
            section: .security,
            title: "Security",
            detail: "Ring, cameras, alerts",
            status: ringNeedsAuth ? "Auth" : store.aspenSecuritySnapshot.status,
            metric: store.aspenRingSnapshot.readinessLabel,
            symbolName: "lock.shield.fill",
            tint: needsReview ? .orange : .blue
        )
    }

    private var profileWorkspace: AppWorkspaceItem {
        AppWorkspaceItem(
            section: .profile,
            title: "Profile",
            detail: "\(store.profileName), \(store.appTheme.title) mode",
            status: "Settings",
            metric: store.unit.shortTitle,
            symbolName: "person.crop.circle",
            tint: .purple
        )
    }
}

private struct AppWorkspaceGroup: Identifiable {
    var id: String { title }
    var title: String
    var workspaces: [AppWorkspaceItem]
}

private struct AppWorkspaceItem: Identifiable {
    var id: WeatherWorkspaceSection { section }
    var section: WeatherWorkspaceSection
    var title: String
    var detail: String
    var status: String
    var metric: String
    var symbolName: String
    var tint: Color
}

private struct AppWorkspaceGroupView: View {
    var group: AppWorkspaceGroup
    var selectedSection: WeatherWorkspaceSection
    var select: (WeatherWorkspaceSection) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(group.title)
                .font(.caption.weight(.heavy))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .padding(.horizontal, 8)

            VStack(spacing: 2) {
                ForEach(group.workspaces) { workspace in
                    AppWorkspaceRow(
                        item: workspace,
                        isSelected: selectedSection.workspaceRoot == workspace.section
                    ) {
                        select(workspace.section)
                    }
                }
            }
        }
    }
}

private struct AppWorkspaceRow: View {
    var item: AppWorkspaceItem
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ZStack(alignment: .leading) {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(item.tint)
                            .frame(width: 4, height: 34)
                            .offset(x: -8)
                    }

                    Image(systemName: item.symbolName)
                        .font(.callout.weight(.heavy))
                        .foregroundStyle(isSelected ? item.tint : .secondary)
                        .frame(width: 32, height: 32)
                        .background(item.tint.opacity(isSelected ? 0.18 : 0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title)
                        .font(.callout.weight(.heavy))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(item.detail)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: 3) {
                    Text(item.status)
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(item.tint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)

                    Text(item.metric)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
                .frame(width: 72, alignment: .trailing)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(rowBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? item.tint.opacity(0.45) : Color.primary.opacity(0.06), lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .help(item.title)
    }

    private var rowBackground: some ShapeStyle {
        if isSelected {
            return AnyShapeStyle(item.tint.opacity(0.12))
        }
        return AnyShapeStyle(Color.clear)
    }
}

private struct AppSidebarLocationStrip: View {
    @EnvironmentObject private var store: WeatherStore

    private var alertCount: Int {
        store.weatherAlerts.filter(\.properties.isSevereRelevant).count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(.secondary)

                Text(store.selectedPlace.displayName)
                    .font(.callout.weight(.heavy))
                    .lineLimit(1)

                Spacer(minLength: 0)

                if store.isLoading || store.isLoadingWorld || store.isLoadingAspenSecurity || store.isLoadingHomeAutomation {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            HStack(spacing: 7) {
                AppSidebarPill(title: alertCount == 0 ? "Clear" : "\(alertCount) alerts", tint: alertCount == 0 ? .green : .red)
                AppSidebarPill(title: store.aspenRingSnapshot.readinessLabel, tint: store.aspenRingSnapshot.provider?.needsAuth == true ? .orange : .blue)
            }

            Text(store.statusText.isEmpty ? store.selectedPlace.subtitle : store.statusText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(13)
        .background(.bar)
    }
}

private struct AppSidebarPill: View {
    var title: String
    var tint: Color

    var body: some View {
        Text(title)
            .font(.caption2.weight(.heavy))
            .lineLimit(1)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(tint.opacity(0.15), in: Capsule())
            .foregroundStyle(tint)
    }
}
