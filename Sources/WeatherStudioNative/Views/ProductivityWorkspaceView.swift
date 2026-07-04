import SwiftUI

struct ProductivityWorkspaceView: View {
    @EnvironmentObject private var store: WeatherStore
    var forecast: ForecastResponse
    @Binding var selectedPanel: ProductivityPanel

    private var weatherTasks: [ProductivityTask] {
        var tasks: [ProductivityTask] = []
        let severeAlerts = store.weatherAlerts.filter(\.properties.isSevereRelevant)

        if let alert = severeAlerts.first {
            tasks.append(.init(
                title: "Review weather warning",
                detail: alert.properties.headline ?? alert.properties.event,
                status: "High",
                symbolName: "exclamationmark.triangle.fill",
                tint: .red
            ))
        }

        if store.aspenRingSnapshot.provider?.needsAuth == true {
            tasks.append(.init(
                title: "Reconnect Ring",
                detail: "Ring needs auth before camera and alert monitoring can be treated as live.",
                status: "Auth",
                symbolName: "person.badge.key.fill",
                tint: .orange
            ))
        }

        if !store.homeAutomationSnapshot.providersNeedingAttention.isEmpty {
            tasks.append(.init(
                title: "Review home providers",
                detail: "\(store.homeAutomationSnapshot.providersNeedingAttention.count) smart-home providers need attention.",
                status: "Home",
                symbolName: "house.badge.exclamationmark.fill",
                tint: .orange
            ))
        }

        if !store.aspenNetworkSyncSnapshot.hasEvidence {
            tasks.append(.init(
                title: "Publish Network sync",
                detail: "Aspen Command Network has not published the shared evidence file yet.",
                status: "Pending",
                symbolName: "network.badge.shield.half.filled",
                tint: .indigo
            ))
        }

        if store.weatherAlarms.filter(\.isEnabled).isEmpty {
            tasks.append(.init(
                title: "Set a weather alarm",
                detail: "No active clock alarms are configured for the selected place.",
                status: "Optional",
                symbolName: "alarm.fill",
                tint: .blue
            ))
        }

        tasks.append(.init(
            title: "Connect calendar",
            detail: "Calendar is ready for Google, Apple, or Outlook bridge wiring.",
            status: "Connector",
            symbolName: "calendar.badge.plus",
            tint: .mint
        ))

        tasks.append(.init(
            title: "Connect email triage",
            detail: "Email task extraction needs Gmail or Outlook permission before live mail appears.",
            status: "Connector",
            symbolName: "envelope.badge.fill",
            tint: .cyan
        ))

        return tasks
    }

    var body: some View {
        panelContent
        .background(backgroundFill)
    }

    @ViewBuilder
    private var panelContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ProductivityHero(
                    title: selectedPanel.title,
                    subtitle: selectedPanel.heroSubtitle,
                    status: selectedPanel.status,
                    symbolName: selectedPanel.symbolName,
                    tint: selectedPanel.tint,
                    appTheme: store.appTheme
                )

                switch selectedPanel {
                case .briefing:
                    briefingPanel
                case .calendar:
                    calendarPanel
                case .email:
                    emailPanel
                case .tasks:
                    tasksPanel
                case .connectors:
                    connectorsPanel
                }
            }
            .frame(maxWidth: 1120, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .top)
            .padding(18)
        }
    }

    private var briefingPanel: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: 12)], alignment: .leading, spacing: 12) {
            ProductivityInfoCard(title: "Weather Context", value: "\(WeatherFormatters.rounded(forecast.current.apparentTemperature))\(store.unit.symbol)", detail: "\(forecast.currentCondition.title) · feels like now", symbolName: forecast.currentCondition.symbolName, tint: store.appTheme.accentColor)
            ProductivityInfoCard(title: "Calendar", value: "Offline", detail: "No live calendar bridge is configured yet.", symbolName: "calendar.badge.exclamationmark", tint: .orange)
            ProductivityInfoCard(title: "Email", value: "Offline", detail: "No Gmail or Outlook permission has been granted yet.", symbolName: "envelope.badge", tint: .orange)
            ProductivityInfoCard(title: "Tasks", value: "\(weatherTasks.count)", detail: "Real app-state tasks ready for review.", symbolName: "checklist", tint: .blue)
        }
    }

    private var calendarPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            ProductivityNotice(
                title: "Calendar bridge not connected",
                detail: "This workspace is ready for Apple Calendar, Google Calendar, or Outlook Calendar, but no live calendar permission has been configured in this app yet.",
                symbolName: "calendar.badge.plus",
                tint: .orange
            )

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: 12)], alignment: .leading, spacing: 12) {
                ProductivityInfoCard(title: "Today", value: "No live events", detail: "Calendar data will appear here after a connector is added.", symbolName: "calendar", tint: .mint)
                ProductivityInfoCard(title: "Weather Overlay", value: "Ready", detail: "Meetings can inherit forecast, travel, and warning context.", symbolName: "cloud.sun.fill", tint: store.appTheme.accentColor)
                ProductivityInfoCard(title: "Time Zones", value: "\(store.comparisonPlaces.count)", detail: "Saved places are ready for calendar region context.", symbolName: "globe.americas.fill", tint: .blue)
            }
        }
    }

    private var emailPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            ProductivityNotice(
                title: "Email command lane is ready for connectors",
                detail: "Planner can own inbox triage, email-to-task extraction, and calendar follow-up. Live mail still needs Apple Mail, Gmail, or Outlook permission before the app reads real messages.",
                symbolName: "envelope.badge.fill",
                tint: .orange
            )

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 210), spacing: 12)], alignment: .leading, spacing: 12) {
                EmailProviderCard(title: "Apple Mail", status: "Permission", detail: "Fastest local Mac path. Requires user-approved Mail/Automation access.", symbolName: "mail.stack.fill", tint: .blue)
                EmailProviderCard(title: "Gmail", status: "OAuth", detail: "Best for Google accounts, labels, search, and cloud sync.", symbolName: "envelope.fill", tint: .cyan)
                EmailProviderCard(title: "Outlook", status: "OAuth", detail: "Best for Microsoft mail, calendar, and work account task flow.", symbolName: "envelope.badge.fill", tint: .indigo)
            }

            EmailTriageBoard(
                lanes: [
                    .init(title: "Weather Sensitive", status: severeAlertCount == 0 ? "Clear" : "Watch", detail: severeAlertCount == 0 ? "No severe weather emails would be elevated right now." : "Weather warnings should pin travel, school, home, and appointment emails.", symbolName: "cloud.bolt.rain.fill", tint: severeAlertCount == 0 ? .green : .red),
                    .init(title: "Home + Security", status: store.aspenRingSnapshot.readinessLabel, detail: "Ring, provider auth, device, and alarm emails can become home tasks.", symbolName: "lock.shield.fill", tint: store.aspenRingSnapshot.provider?.needsAuth == true ? .orange : .blue),
                    .init(title: "Calendar Follow-Up", status: "Ready", detail: "Meeting invites, travel notes, and date/time promises can route to Planner.", symbolName: "calendar.badge.clock", tint: .mint),
                    .init(title: "Action Items", status: "\(weatherTasks.count)", detail: "Extracted email tasks will join the same action queue as weather and home tasks.", symbolName: "checklist", tint: .orange)
                ]
            )

            EmailRuleList(
                rules: [
                    .init(title: "Urgent Weather", detail: "Flag emails mentioning closures, warnings, travel delays, power, flooding, heat, snow, or tornado terms.", tint: .red),
                    .init(title: "Appointments", detail: "Turn dates, times, confirmations, and reschedule requests into Planner follow-ups.", tint: .mint),
                    .init(title: "Home Operations", detail: "Promote Ring, security, utility, smart-home, and delivery messages into Home/Security tasks.", tint: .blue),
                    .init(title: "Bills + Admin", detail: "Collect invoices, renewals, deadlines, and account notices without claiming live mail access yet.", tint: .orange)
                ]
            )

            HStack(spacing: 10) {
                Button {
                    selectedPanel = .connectors
                } label: {
                    Label("Open Connectors", systemImage: "link.badge.plus")
                }
                .buttonStyle(.borderedProminent)
                .tint(.cyan)

                Button {
                    selectedPanel = .tasks
                } label: {
                    Label("View Task Queue", systemImage: "checklist")
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var tasksPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(weatherTasks) { task in
                ProductivityTaskRow(task: task)
            }
        }
    }

    private var connectorsPanel: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 12)], alignment: .leading, spacing: 12) {
            ProductivityConnectorCard(title: "Apple Calendar", status: "Not Wired", detail: "Native EventKit permission can be added for local Mac calendar events.", symbolName: "calendar", tint: .mint)
            ProductivityConnectorCard(title: "Google Calendar", status: "Needs OAuth", detail: "Google Calendar requires an account connector before events can appear.", symbolName: "calendar.badge.plus", tint: .blue)
            ProductivityConnectorCard(title: "Gmail", status: "Needs OAuth", detail: "Gmail task extraction requires explicit mailbox permission.", symbolName: "envelope.fill", tint: .cyan)
            ProductivityConnectorCard(title: "Outlook", status: "Needs OAuth", detail: "Outlook mail and calendar require Microsoft account permission.", symbolName: "envelope.badge.fill", tint: .indigo)
        }
    }

    private var backgroundFill: some View {
        LinearGradient(
            colors: store.appTheme.backgroundColors(for: forecast.currentCondition),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(Color.black.opacity(store.appTheme == .military ? 0.14 : 0.02))
    }

    private var severeAlertCount: Int {
        store.weatherAlerts.filter(\.properties.isSevereRelevant).count
    }
}

enum ProductivityPanel: String, CaseIterable, Identifiable {
    case briefing
    case calendar
    case email
    case tasks
    case connectors

    var id: String { rawValue }

    var title: String {
        switch self {
        case .briefing: "Briefing"
        case .calendar: "Calendar"
        case .email: "Email"
        case .tasks: "Tasks"
        case .connectors: "Connectors"
        }
    }

    var detail: String {
        switch self {
        case .briefing: "daily command"
        case .calendar: "events + time"
        case .email: "mail triage"
        case .tasks: "action queue"
        case .connectors: "accounts"
        }
    }

    var heroSubtitle: String {
        switch self {
        case .briefing: "Weather, calendar, email, and task context in one planning workspace."
        case .calendar: "Event timelines, time zones, and weather-aware scheduling."
        case .email: "Inbox triage and email-to-task extraction once a mail connector is authorized."
        case .tasks: "Action queue generated from real app state and future email/calendar inputs."
        case .connectors: "Permission and account readiness for calendar and email providers."
        }
    }

    var status: String {
        switch self {
        case .briefing: "LOCAL"
        case .calendar: "CONNECTOR NEEDED"
        case .email: "CONNECTOR NEEDED"
        case .tasks: "READY"
        case .connectors: "SETUP"
        }
    }

    var symbolName: String {
        switch self {
        case .briefing: "rectangle.grid.2x2.fill"
        case .calendar: "calendar.badge.clock"
        case .email: "envelope.badge.fill"
        case .tasks: "checklist"
        case .connectors: "link.badge.plus"
        }
    }

    var tint: Color {
        switch self {
        case .briefing: .green
        case .calendar: .mint
        case .email: .cyan
        case .tasks: .blue
        case .connectors: .orange
        }
    }
}

private struct ProductivityTask: Identifiable {
    var id: String { title + status }
    var title: String
    var detail: String
    var status: String
    var symbolName: String
    var tint: Color
}

private struct ProductivityHero: View {
    var title: String
    var subtitle: String
    var status: String
    var symbolName: String
    var tint: Color
    var appTheme: AppDisplayTheme

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbolName)
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 64, height: 64)
                .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(title)
                        .font(.system(size: 28, weight: .heavy, design: appTheme == .military ? .monospaced : .rounded))
                        .lineLimit(1)

                    Text(status)
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(tint)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(tint.opacity(0.14), in: Capsule())
                }

                Text(subtitle)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer()
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct ProductivityInfoCard: View {
    var title: String
    var value: String
    var detail: String
    var symbolName: String
    var tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: symbolName)
                .font(.title2.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 42, height: 42)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            Text(title)
                .font(.headline.weight(.bold))

            Text(value)
                .font(.title3.weight(.heavy))
                .lineLimit(1)

            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(3)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 178, alignment: .topLeading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct ProductivityNotice: View {
    var title: String
    var detail: String
    var symbolName: String
    var tint: Color

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbolName)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 36, height: 36)
                .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline.weight(.bold))

                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct ProductivityTaskRow: View {
    var task: ProductivityTask

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: task.symbolName)
                .font(.headline.weight(.bold))
                .foregroundStyle(task.tint)
                .frame(width: 38, height: 38)
                .background(task.tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.headline.weight(.bold))

                Text(task.detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }

            Spacer()

            Text(task.status)
                .font(.caption.weight(.heavy))
                .foregroundStyle(task.tint)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(task.tint.opacity(0.14), in: Capsule())
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct ProductivityConnectorCard: View {
    var title: String
    var status: String
    var detail: String
    var symbolName: String
    var tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: symbolName)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(tint)

                Spacer()

                Text(status)
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(tint)
            }

            Text(title)
                .font(.headline.weight(.bold))

            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(4)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 148, alignment: .topLeading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct EmailTriageLane: Identifiable {
    var id: String { title }
    var title: String
    var status: String
    var detail: String
    var symbolName: String
    var tint: Color
}

private struct EmailExtractionRule: Identifiable {
    var id: String { title }
    var title: String
    var detail: String
    var tint: Color
}

private struct EmailProviderCard: View {
    var title: String
    var status: String
    var detail: String
    var symbolName: String
    var tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: symbolName)
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(tint)

                Spacer()

                Text(status)
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(tint)
            }

            Text(title)
                .font(.headline.weight(.heavy))

            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(4)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 144, alignment: .topLeading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct EmailTriageBoard: View {
    var lanes: [EmailTriageLane]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Inbox Triage Lanes", systemImage: "rectangle.3.group.fill")
                .font(.headline.weight(.heavy))

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: 12)], alignment: .leading, spacing: 12) {
                ForEach(lanes) { lane in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: lane.symbolName)
                            .font(.headline.weight(.heavy))
                            .foregroundStyle(lane.tint)
                            .frame(width: 38, height: 38)
                            .background(lane.tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(lane.title)
                                    .font(.callout.weight(.heavy))
                                    .lineLimit(1)

                                Spacer()

                                Text(lane.status)
                                    .font(.caption2.weight(.heavy))
                                    .foregroundStyle(lane.tint)
                            }

                            Text(lane.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(4)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, minHeight: 116, alignment: .topLeading)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        }
    }
}

private struct EmailRuleList: View {
    var rules: [EmailExtractionRule]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Extraction Rules", systemImage: "text.badge.checkmark")
                .font(.headline.weight(.heavy))

            VStack(spacing: 8) {
                ForEach(rules) { rule in
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(rule.tint)
                            .frame(width: 8, height: 8)
                            .padding(.top, 5)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(rule.title)
                                .font(.callout.weight(.heavy))

                            Text(rule.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(3)
                        }

                        Spacer()
                    }
                    .padding(12)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        }
    }
}

private struct ProductivitySidebarStatus: View {
    var title: String
    var value: String
    var symbolName: String
    var tint: Color

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: symbolName)
                .foregroundStyle(tint)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption.weight(.heavy))

                Text(value)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}
