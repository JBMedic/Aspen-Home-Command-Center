import SwiftUI

struct WeatherVitalsView: View {
    var forecast: ForecastResponse
    var unit: TemperatureUnit
    var appTheme: AppDisplayTheme

    private var current: CurrentWeather { forecast.current }
    private var currentHour: HourlyForecastEntry? { forecast.hourlyEntries(limit: 1).first }
    private var today: DailyForecastEntry? { forecast.dailyEntries().first }

    private let columns = [
        GridItem(.adaptive(minimum: 150), spacing: 10)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(appTheme == .military ? "METAR-STYLE DETAIL" : "Weather Details")
                    .font(appTheme == .military ? .headline.monospaced().weight(.bold) : .headline.bold())

                Spacer()

                Text(rainSummary)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(appTheme.accentColor)
                    .lineLimit(1)
            }

            LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                ForEach(vitalItems) { item in
                    VitalsTile(item: item, appTheme: appTheme)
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

    private var rainSummary: String {
        let entries = forecast.hourlyEntries(limit: 12)
        let maxRain = entries.map(\.precipitationProbability).max() ?? 0
        return "Next 12 hr max rain \(WeatherFormatters.rounded(maxRain))%"
    }

    private var vitalItems: [VitalItem] {
        let rainValue = "\(current.rain.formatted(.number.precision(.fractionLength(0...2)))) \(unit.precipitationDisplayUnit)"
        let showers = current.showers.formatted(.number.precision(.fractionLength(0...2)))
        let snow = current.snowfall.formatted(.number.precision(.fractionLength(0...2)))
        let sunrise = today.map { WeatherFormatters.compactTimeLabel(fromDateTime: $0.sunrise) } ?? "--"
        let sunset = today.map { WeatherFormatters.compactTimeLabel(fromDateTime: $0.sunset) } ?? "--"
        let daylight = today.map { WeatherFormatters.durationHours($0.daylightDuration) } ?? "--"
        let sunshine = today.map { WeatherFormatters.durationHours($0.sunshineDuration) } ?? "--"
        let rainChance = WeatherFormatters.rounded(currentHour?.precipitationProbability ?? 0)
        let dewPoint = WeatherFormatters.rounded(currentHour?.dewPoint ?? current.apparentTemperature)
        let uvIndex = WeatherFormatters.rounded(currentHour?.uvIndex ?? today?.uvIndexMax ?? 0)

        return [
            VitalItem(title: "Feels Like", value: "\(WeatherFormatters.rounded(current.apparentTemperature))\(unit.symbol)", detail: "Current comfort", symbol: "thermometer.medium"),
            VitalItem(title: "Rain Chance", value: "\(rainChance)%", detail: "This hour", symbol: "cloud.rain.fill"),
            VitalItem(title: "Humidity", value: "\(WeatherFormatters.rounded(current.relativeHumidity))%", detail: "Relative humidity", symbol: "humidity.fill"),
            VitalItem(title: "Dew Point", value: "\(dewPoint)\(unit.symbol)", detail: "Moisture point", symbol: "drop.degreesign.fill"),
            VitalItem(title: "Visibility", value: WeatherFormatters.visibility(currentHour?.visibility ?? 0, unit: unit), detail: "Surface visibility", symbol: "eye.fill"),
            VitalItem(title: "UV Index", value: uvIndex, detail: "Current hour", symbol: "sun.max.fill"),
            VitalItem(title: "Wind", value: "\(WeatherFormatters.rounded(current.windSpeed)) \(unit.windDisplayUnit)", detail: "Gusts \(WeatherFormatters.rounded(current.windGusts))", symbol: "wind"),
            VitalItem(title: "Pressure", value: "\(WeatherFormatters.rounded(current.pressure)) hPa", detail: "Surface \(WeatherFormatters.rounded(current.surfacePressure))", symbol: "gauge.with.dots.needle.67percent"),
            VitalItem(title: "Cloud Cover", value: "\(WeatherFormatters.rounded(current.cloudCover))%", detail: "Sky coverage", symbol: "cloud.fill"),
            VitalItem(title: "Rain Now", value: rainValue, detail: "Showers \(showers) · Snow \(snow)", symbol: "cloud.drizzle.fill"),
            VitalItem(title: "Sunrise", value: sunrise, detail: "Sunset \(sunset)", symbol: "sunrise.fill"),
            VitalItem(title: "Daylight", value: daylight, detail: "Sunshine \(sunshine)", symbol: "sun.horizon.fill")
        ]
    }
}

private struct VitalItem: Identifiable {
    var id: String { title }
    var title: String
    var value: String
    var detail: String
    var symbol: String
}

private struct VitalsTile: View {
    var item: VitalItem
    var appTheme: AppDisplayTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(item.title, systemImage: item.symbol)
                .font(appTheme == .military ? .caption.monospaced().weight(.semibold) : .caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Text(item.value)
                .font(appTheme == .military ? .title3.monospaced().weight(.bold) : .title3.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Text(item.detail)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(12)
        .frame(minHeight: 92, alignment: .leading)
        .background(appTheme == .military ? Color.black.opacity(0.22) : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(appTheme.panelStroke.opacity(appTheme == .military ? 1 : 0))
        }
    }
}
