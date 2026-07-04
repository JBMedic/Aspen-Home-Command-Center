import SwiftUI

struct MetricsGridView: View {
    var forecast: ForecastResponse
    var unit: TemperatureUnit

    private let columns = [
        GridItem(.adaptive(minimum: 145), spacing: 10)
    ]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
            MetricTile(
                title: "Wind",
                value: "\(WeatherFormatters.rounded(forecast.current.windSpeed)) \(unit.windDisplayUnit)",
                detail: "Gusts \(WeatherFormatters.rounded(forecast.current.windGusts))",
                symbol: "wind"
            )

            MetricTile(
                title: "Humidity",
                value: "\(WeatherFormatters.rounded(forecast.current.relativeHumidity))%",
                detail: "Feels \(WeatherFormatters.rounded(forecast.current.apparentTemperature))\(unit.symbol)",
                symbol: "humidity.fill"
            )

            MetricTile(
                title: "Rain",
                value: "\(forecast.current.precipitation.formatted(.number.precision(.fractionLength(0...2)))) \(unit.precipitationDisplayUnit)",
                detail: "Now",
                symbol: "drop.fill"
            )

            MetricTile(
                title: "Pressure",
                value: "\(WeatherFormatters.rounded(forecast.current.pressure)) hPa",
                detail: "Sea level",
                symbol: "gauge.with.dots.needle.67percent"
            )

            MetricTile(
                title: "Clouds",
                value: "\(WeatherFormatters.rounded(forecast.current.cloudCover))%",
                detail: "Current cover",
                symbol: "cloud.fill"
            )

            MetricTile(
                title: "Direction",
                value: "\(WeatherFormatters.rounded(forecast.current.windDirection))°",
                detail: "Wind bearing",
                symbol: "location.north.line.fill"
            )
        }
    }
}

private struct MetricTile: View {
    var title: String
    var value: String
    var detail: String
    var symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(title, systemImage: symbol)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer()
            }

            Text(value)
                .font(.title2.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(13)
        .frame(minHeight: 96, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
