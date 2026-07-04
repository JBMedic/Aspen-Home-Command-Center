import SwiftUI

struct EmergencyWarningPopup: View {
    var warning: EmergencyWeatherWarning
    var acknowledge: () -> Void
    var refreshAlerts: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: warning.symbolName)
                    .symbolRenderingMode(.hierarchical)
                    .font(.system(size: 44, weight: .bold))
                    .foregroundStyle(.red)
                    .frame(width: 54)

                VStack(alignment: .leading, spacing: 7) {
                    Text(warning.event.uppercased())
                        .font(.caption.monospaced().weight(.bold))
                        .foregroundStyle(.red)

                    Text(warning.headline)
                        .font(.title2.weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)

                    Text(warning.placeName)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }

            HStack(spacing: 8) {
                WarningBadge(title: "Severity", value: warning.severity)
                WarningBadge(title: "Urgency", value: warning.urgency)
                WarningBadge(title: "Certainty", value: warning.certainty)
            }

            VStack(alignment: .leading, spacing: 8) {
                Label("Issued \(warning.issued)", systemImage: "clock.badge.exclamationmark")
                Label("Expires \(warning.expires)", systemImage: "timer")
            }
            .font(.callout)
            .foregroundStyle(.secondary)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    WarningTextBlock(title: "Alert", bodyText: warning.description)
                    WarningTextBlock(title: "Instructions", bodyText: warning.instruction)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 250)

            HStack {
                Button {
                    refreshAlerts()
                } label: {
                    Label("Refresh Alerts", systemImage: "arrow.clockwise")
                }

                Spacer()

                Button(role: .cancel) {
                    acknowledge()
                } label: {
                    Text("Acknowledge")
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 560)
        .background(.regularMaterial)
    }
}

private struct WarningBadge: View {
    var title: String
    var value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)

            Text(value)
                .font(.callout.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.red.opacity(0.24))
        }
    }
}

private struct WarningTextBlock: View {
    var title: String
    var bodyText: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline.weight(.bold))

            Text(bodyText)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
    }
}
