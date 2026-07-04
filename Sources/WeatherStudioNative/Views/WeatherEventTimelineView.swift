import SwiftUI

struct WeatherEventTimelineView: View {
    var forecast: ForecastResponse
    var unit: TemperatureUnit
    var appTheme: AppDisplayTheme
    var alerts: [WeatherAlertFeature]
    var alertStatusText: String
    var isLoadingAlerts: Bool

    private var history: [HourlyForecastEntry] {
        forecast.historicalHourlyEntries()
    }

    private var future: [HourlyForecastEntry] {
        forecast.hourlyEntries(limit: 24 * 7)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label(title, systemImage: "timeline.selection")
                    .font(appTheme == .military ? .headline.monospaced().weight(.bold) : .headline.bold())

                Spacer()

                if isLoadingAlerts {
                    ProgressView()
                        .controlSize(.small)
                }

                Text("92-day history · 7-day forecast")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(appTheme.accentColor)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 290), spacing: 10)], alignment: .leading, spacing: 10) {
                ForEach(eventRows) { row in
                    WeatherEventCard(row: row, appTheme: appTheme)
                }
            }
        }
        .padding(14)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.panelStroke)
        }
    }

    private var title: String {
        appTheme == .military ? "PRECIP / HAZARD LOG" : "Event History & Forecast"
    }

    private var eventRows: [WeatherEventRow] {
        [
            rainRow,
            snowRow,
            stormRow,
            tornadoRow
        ]
    }

    private var rainRow: WeatherEventRow {
        let last = history.first { rainAmount(for: $0) > rainThreshold }
        let next = future.first { rainAmount(for: $0) > rainThreshold || $0.precipitationProbability >= 35 }
        let total = future.reduce(0) { $0 + rainAmount(for: $1) }
        let maxChance = future.map(\.precipitationProbability).max() ?? 0

        return WeatherEventRow(
            title: "Rain",
            symbolName: "cloud.rain.fill",
            last: lastEventState(
                entry: last,
                amount: last.map { rainAmount(for: $0) },
                unitLabel: unit.precipitationDisplayUnit,
                emptyValue: "No rain",
                emptyDetail: "None measured in 92-day lookback"
            ),
            next: nextEventState(
                entry: next,
                amount: next.map { rainAmount(for: $0) },
                unitLabel: unit.precipitationDisplayUnit,
                emptyValue: "No rain forecast",
                emptyDetail: "7-day total \(WeatherFormatters.eventAmount(total, unitLabel: unit.precipitationDisplayUnit))",
                prefix: "\(WeatherFormatters.rounded(maxChance))% max chance"
            )
        )
    }

    private var snowRow: WeatherEventRow {
        let last = history.first { snowAmount(for: $0) > snowThreshold || ($0.snowDepth ?? 0) > 0 }
        let next = future.first { snowAmount(for: $0) > snowThreshold }
        let total = future.reduce(0) { $0 + snowAmount(for: $1) }

        return WeatherEventRow(
            title: "Snow",
            symbolName: "snowflake",
            last: snowLastState(entry: last),
            next: snowNextState(entry: next, total: total)
        )
    }

    private var stormRow: WeatherEventRow {
        let last = history.first { $0.condition.theme == .storm }
        let next = future.first { $0.condition.theme == .storm }

        return WeatherEventRow(
            title: "Thunderstorm",
            symbolName: "cloud.bolt.rain.fill",
            last: stormState(
                label: "Last",
                entry: last,
                emptyValue: "No storm",
                emptyDetail: "None detected in 92-day lookback"
            ),
            next: stormState(
                label: "Next",
                entry: next,
                emptyValue: "No storm forecast",
                emptyDetail: "No thunderstorm code in 7-day forecast"
            )
        )
    }

    private var tornadoRow: WeatherEventRow {
        let tornadoAlert = alerts.first { $0.properties.isTornadoRelevant }
        let severeAlert = alerts.first { $0.properties.isSevereRelevant }
        let activeAlert = tornadoAlert ?? severeAlert

        return WeatherEventRow(
            title: "Tornado / Severe",
            symbolName: "tornado",
            last: alertState(
                label: "Tornado",
                alert: tornadoAlert,
                emptyValue: "No tornado alert",
                emptyDetail: alertStatusText
            ),
            next: alertState(
                label: "Current feed",
                alert: activeAlert,
                emptyValue: "No severe alert",
                emptyDetail: "NWS watch/warning feed, not a tornado model"
            )
        )
    }

    private func rainAmount(for entry: HourlyForecastEntry) -> Double {
        let typedRain = entry.rain + entry.showers
        if typedRain > 0 { return typedRain }
        return entry.condition.theme == .rain || entry.condition.theme == .storm ? entry.precipitation : 0
    }

    private func snowAmount(for entry: HourlyForecastEntry) -> Double {
        entry.snowfall
    }

    private var rainThreshold: Double {
        unit == .fahrenheit ? 0.005 : 0.1
    }

    private var snowThreshold: Double {
        unit == .fahrenheit ? 0.005 : 0.05
    }

    private func lastEventState(
        entry: HourlyForecastEntry?,
        amount: Double?,
        unitLabel: String,
        emptyValue: String,
        emptyDetail: String
    ) -> WeatherEventState {
        guard let entry, let amount else {
            return WeatherEventState(label: "Last", value: emptyValue, detail: emptyDetail)
        }

        return WeatherEventState(
            label: "Last",
            value: WeatherFormatters.eventTimeLabel(fromDateTime: entry.time),
            detail: "\(WeatherFormatters.eventAmount(amount, unitLabel: unitLabel)) measured"
        )
    }

    private func nextEventState(
        entry: HourlyForecastEntry?,
        amount: Double?,
        unitLabel: String,
        emptyValue: String,
        emptyDetail: String,
        prefix: String
    ) -> WeatherEventState {
        guard let entry else {
            return WeatherEventState(label: "Next", value: emptyValue, detail: emptyDetail)
        }

        let measured = amount ?? 0
        let amountText = WeatherFormatters.eventAmount(measured, unitLabel: unitLabel)

        return WeatherEventState(
            label: "Next",
            value: WeatherFormatters.eventTimeLabel(fromDateTime: entry.time),
            detail: "\(prefix) · \(amountText) expected"
        )
    }

    private func snowLastState(entry: HourlyForecastEntry?) -> WeatherEventState {
        guard let entry else {
            return WeatherEventState(label: "Last", value: "No snow", detail: "None measured in 92-day lookback")
        }

        var details = [
            "\(WeatherFormatters.eventAmount(snowAmount(for: entry), unitLabel: unit.snowfallDisplayUnit)) snowfall"
        ]

        if let snowDepth = entry.snowDepth {
            details.append("depth \(WeatherFormatters.eventAmount(snowDepth, unitLabel: unit.snowDepthDisplayUnit))")
        }

        return WeatherEventState(
            label: "Last",
            value: WeatherFormatters.eventTimeLabel(fromDateTime: entry.time),
            detail: details.joined(separator: " · ")
        )
    }

    private func snowNextState(entry: HourlyForecastEntry?, total: Double) -> WeatherEventState {
        guard let entry else {
            return WeatherEventState(
                label: "Next",
                value: "No snow forecast",
                detail: "7-day total \(WeatherFormatters.eventAmount(total, unitLabel: unit.snowfallDisplayUnit))"
            )
        }

        return WeatherEventState(
            label: "Next",
            value: WeatherFormatters.eventTimeLabel(fromDateTime: entry.time),
            detail: "\(WeatherFormatters.eventAmount(snowAmount(for: entry), unitLabel: unit.snowfallDisplayUnit)) expected"
        )
    }

    private func stormState(label: String, entry: HourlyForecastEntry?, emptyValue: String, emptyDetail: String) -> WeatherEventState {
        guard let entry else {
            return WeatherEventState(label: label, value: emptyValue, detail: emptyDetail)
        }

        return WeatherEventState(
            label: label,
            value: WeatherFormatters.eventTimeLabel(fromDateTime: entry.time),
            detail: "\(entry.condition.title) · \(WeatherFormatters.eventAmount(entry.precipitation, unitLabel: unit.precipitationDisplayUnit)) precip"
        )
    }

    private func alertState(label: String, alert: WeatherAlertFeature?, emptyValue: String, emptyDetail: String) -> WeatherEventState {
        guard let alert else {
            return WeatherEventState(label: label, value: emptyValue, detail: emptyDetail)
        }

        let properties = alert.properties
        let severity = [properties.severity, properties.urgency, properties.certainty]
            .compactMap { $0 }
            .joined(separator: " · ")

        return WeatherEventState(
            label: label,
            value: properties.event,
            detail: "\(properties.issuedTimeLabel) · \(severity.isEmpty ? "NWS alert" : severity)"
        )
    }
}

private struct WeatherEventRow: Identifiable {
    var id: String { title }
    var title: String
    var symbolName: String
    var last: WeatherEventState
    var next: WeatherEventState
}

private struct WeatherEventState {
    var label: String
    var value: String
    var detail: String
}

private struct WeatherEventCard: View {
    var row: WeatherEventRow
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(row.title, systemImage: row.symbolName)
                .font(appTheme == .military ? .callout.monospaced().weight(.bold) : .callout.weight(.bold))
                .foregroundStyle(appTheme.accentColor)
                .lineLimit(1)

            HStack(alignment: .top, spacing: 10) {
                EventStateBlock(state: row.last, appTheme: appTheme)
                Divider()
                EventStateBlock(state: row.next, appTheme: appTheme)
            }
        }
        .padding(12)
        .frame(minHeight: 150, alignment: .topLeading)
        .background(appTheme == .military ? Color.black.opacity(0.22) : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.panelStroke.opacity(appTheme == .military ? 1 : 0))
        }
    }
}

private struct EventStateBlock: View {
    var state: WeatherEventState
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(state.label.uppercased())
                .font(appTheme == .military ? .caption2.monospaced().weight(.bold) : .caption2.weight(.bold))
                .foregroundStyle(.secondary)

            Text(state.value)
                .font(appTheme == .military ? .headline.monospaced().weight(.bold) : .headline.weight(.semibold))
                .lineLimit(2)
                .minimumScaleFactor(0.72)

            Text(state.detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .minimumScaleFactor(0.82)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}
