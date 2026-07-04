import Foundation

struct WorldWeatherSnapshot: Identifiable {
    var place: WeatherPlace
    var forecast: ForecastResponse
    var unit: TemperatureUnit

    var id: String { place.id }
    var condition: WeatherCondition { forecast.currentCondition }
    var temperatureLabel: String { "\(WeatherFormatters.rounded(forecast.current.temperature))\(unit.symbol)" }
    var feelsLikeLabel: String { "\(WeatherFormatters.rounded(forecast.current.apparentTemperature))\(unit.symbol)" }
    var windLabel: String { "\(WeatherFormatters.rounded(forecast.current.windSpeed)) \(unit.windDisplayUnit)" }

    var rainChanceLabel: String {
        guard let first = forecast.hourlyEntries(limit: 8).map(\.precipitationProbability).max() else {
            return "--"
        }

        return "\(WeatherFormatters.rounded(first))%"
    }

    var comfortScore: Int {
        let temp = forecast.current.temperature
        let humidity = forecast.current.relativeHumidity
        let wind = forecast.current.windSpeed
        let target = unit == .fahrenheit ? 70.0 : 21.0
        let tempPenalty = min(45, abs(temp - target) * 1.2)
        let humidityPenalty = max(0, humidity - 55) * 0.22
        let windPenalty = max(0, wind - 18) * 0.55
        return max(0, min(100, Int((100 - tempPenalty - humidityPenalty - windPenalty).rounded())))
    }
}
