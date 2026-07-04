import SwiftUI

struct HourlyForecastView: View {
    var entries: [HourlyForecastEntry]
    var unit: TemperatureUnit

    var body: some View {
        ForecastSection(title: "Next 24 Hours", subtitle: hourlySummary) {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                        HourCard(entry: entry, unit: unit, isNow: index == 0)
                    }
                }
                .padding(.bottom, 4)
            }
        }
    }

    private var hourlySummary: String {
        let wetterHours = entries.filter { $0.precipitationProbability >= 40 }.count
        return wetterHours == 0 ? "Low rain odds ahead" : "\(wetterHours) wetter hours ahead"
    }
}

private struct HourCard: View {
    var entry: HourlyForecastEntry
    var unit: TemperatureUnit
    var isNow: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(WeatherFormatters.hourLabel(fromDateTime: entry.time, isNow: isNow))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Image(systemName: entry.condition.symbolName)
                .symbolRenderingMode(.hierarchical)
                .font(.system(size: 27, weight: .semibold))
                .foregroundStyle(entry.condition.theme.accentColor)
                .frame(height: 30)

            Text("\(WeatherFormatters.rounded(entry.temperature))\(unit.symbol)")
                .font(.title3.bold())
                .contentTransition(.numericText())

            VStack(alignment: .leading, spacing: 3) {
                Text(entry.condition.title)
                    .lineLimit(1)

                Text("\(WeatherFormatters.rounded(entry.precipitationProbability))% rain")
                    .foregroundStyle(.secondary)
            }
            .font(.caption)
        }
        .padding(12)
        .frame(width: 106, height: 150, alignment: .topLeading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
