import SwiftUI

struct DailyForecastView: View {
    var entries: [DailyForecastEntry]
    var unit: TemperatureUnit

    var body: some View {
        ForecastSection(title: "7-Day Forecast", subtitle: dailySummary) {
            VStack(spacing: 7) {
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    DailyRow(entry: entry, unit: unit, index: index, minTemperature: minTemperature, maxTemperature: maxTemperature)
                }
            }
        }
    }

    private var minTemperature: Double {
        entries.map(\.temperatureMin).min() ?? 0
    }

    private var maxTemperature: Double {
        entries.map(\.temperatureMax).max() ?? 1
    }

    private var dailySummary: String {
        guard let warmest = entries.max(by: { $0.temperatureMax < $1.temperatureMax }) else {
            return "Forecast unavailable"
        }

        let wettest = entries.map(\.precipitationProbabilityMax).max() ?? 0
        return "\(WeatherFormatters.fullWeekdayLabel(fromDate: warmest.time)) peaks at \(WeatherFormatters.rounded(warmest.temperatureMax))\(unit.symbol) · \(WeatherFormatters.rounded(wettest))% rain max"
    }
}

private struct DailyRow: View {
    var entry: DailyForecastEntry
    var unit: TemperatureUnit
    var index: Int
    var minTemperature: Double
    var maxTemperature: Double

    var body: some View {
        HStack(spacing: 12) {
            Text(WeatherFormatters.weekdayLabel(fromDate: entry.time, index: index))
                .font(.callout.weight(.semibold))
                .frame(width: 54, alignment: .leading)

            Image(systemName: entry.condition.symbolName)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(entry.condition.theme.accentColor)
                .font(.title3)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 6) {
                Text(entry.condition.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                TemperatureRangeBar(
                    low: entry.temperatureMin,
                    high: entry.temperatureMax,
                    minTemperature: minTemperature,
                    maxTemperature: maxTemperature
                )
            }

            Spacer(minLength: 8)

            Text("\(WeatherFormatters.rounded(entry.temperatureMax))° / \(WeatherFormatters.rounded(entry.temperatureMin))°")
                .font(.callout.weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .help("Sunrise \(WeatherFormatters.compactTimeLabel(fromDateTime: entry.sunrise)), sunset \(WeatherFormatters.compactTimeLabel(fromDateTime: entry.sunset))")
    }
}

private struct TemperatureRangeBar: View {
    var low: Double
    var high: Double
    var minTemperature: Double
    var maxTemperature: Double

    var body: some View {
        GeometryReader { proxy in
            let range = max(maxTemperature - minTemperature, 1)
            let start = max(0, (low - minTemperature) / range)
            let width = max(0.12, (high - low) / range)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.secondary.opacity(0.18))

                Capsule()
                    .fill(LinearGradient(colors: [.cyan, .orange], startPoint: .leading, endPoint: .trailing))
                    .frame(width: proxy.size.width * min(width, 1))
                    .offset(x: proxy.size.width * min(start, 0.88))
            }
        }
        .frame(height: 8)
    }
}
