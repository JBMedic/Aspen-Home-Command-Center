import SwiftUI

struct ClimateProjectionView: View {
    @EnvironmentObject private var store: WeatherStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("World Climate")
                            .font(.title2.bold())

                        Text(store.climateStatusText)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button {
                        Task { await store.loadClimateProjection() }
                    } label: {
                        Label("Refresh Climate", systemImage: "arrow.clockwise")
                    }
                    .disabled(store.isLoadingClimate)
                }

                if let summary = store.climateSummary, summary.place.id == store.selectedPlace.id {
                    ClimateSummaryHero(summary: summary)
                    ClimateMetricsGrid(summary: summary)
                } else {
                    UnavailablePanel(
                        title: "Climate projection unavailable",
                        detail: store.isLoadingClimate ? "Loading climate projection" : store.climateStatusText,
                        symbolName: "globe.americas.fill"
                    )
                    .frame(maxWidth: .infinity, minHeight: 380)
                }
            }
            .frame(maxWidth: 1240, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .top)
            .padding(18)
        }
    }
}

private struct ClimateSummaryHero: View {
    var summary: ClimateSummary

    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                Text(summary.place.displayName)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text("\(summary.yearLabel) · \(summary.modelName)")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.secondary)

                Text("Projected annual average \(WeatherFormatters.rounded(summary.averageTemperature))\(summary.unit.symbol)")
                    .font(.title3)
            }

            Spacer()

            ZStack {
                Circle()
                    .stroke(.secondary.opacity(0.18), lineWidth: 18)

                Circle()
                    .trim(from: 0, to: min(max(summary.averageTemperature / (summary.unit == .fahrenheit ? 110 : 43), 0), 1))
                    .stroke(
                        LinearGradient(colors: [.cyan, .orange], startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 18, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 2) {
                    Text(WeatherFormatters.rounded(summary.averageTemperature))
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                    Text(summary.unit.symbol)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 146, height: 146)
        }
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct ClimateMetricsGrid: View {
    var summary: ClimateSummary

    private let columns = [
        GridItem(.adaptive(minimum: 190), spacing: 10)
    ]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
            ClimateMetricTile(
                title: "Hottest Day",
                value: "\(WeatherFormatters.rounded(summary.hottestTemperature))\(summary.unit.symbol)",
                detail: WeatherFormatters.mediumDateLabel(fromDate: summary.hottestDate),
                symbolName: "thermometer.sun.fill"
            )

            ClimateMetricTile(
                title: "Coldest Day",
                value: "\(WeatherFormatters.rounded(summary.coldestTemperature))\(summary.unit.symbol)",
                detail: WeatherFormatters.mediumDateLabel(fromDate: summary.coldestDate),
                symbolName: "thermometer.snowflake"
            )

            ClimateMetricTile(
                title: "Precipitation",
                value: "\(summary.precipitationTotal.formatted(.number.precision(.fractionLength(0...1)))) \(summary.unit.precipitationDisplayUnit)",
                detail: "Projected annual total",
                symbolName: "cloud.rain.fill"
            )

            ClimateMetricTile(
                title: "Hot Days",
                value: "\(summary.hotDays)",
                detail: summary.unit == .fahrenheit ? "Days at or above 90°F" : "Days at or above 32°C",
                symbolName: "sun.max.fill"
            )

            ClimateMetricTile(
                title: "Freeze Days",
                value: "\(summary.freezeDays)",
                detail: summary.unit == .fahrenheit ? "Days at or below 32°F" : "Days at or below 0°C",
                symbolName: "snowflake"
            )

            ClimateMetricTile(
                title: "Projection",
                value: summary.yearLabel,
                detail: "Climate model scenario data",
                symbolName: "chart.line.uptrend.xyaxis"
            )
        }
    }
}

private struct ClimateMetricTile: View {
    var title: String
    var value: String
    var detail: String
    var symbolName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: symbolName)
                .font(.callout.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(value)
                .font(.title2.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(minHeight: 116, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
