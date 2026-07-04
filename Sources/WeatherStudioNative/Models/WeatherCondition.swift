import Foundation

struct WeatherCondition: Equatable {
    enum Theme: String, Equatable {
        case clear
        case cloudy
        case fog
        case rain
        case snow
        case storm
        case night
    }

    var code: Int
    var title: String
    var symbolName: String
    var theme: Theme

    static func resolve(code: Int, isDay: Bool = true) -> WeatherCondition {
        let condition: WeatherCondition

        switch code {
        case 0:
            condition = WeatherCondition(code: code, title: "Clear sky", symbolName: "sun.max.fill", theme: .clear)
        case 1:
            condition = WeatherCondition(code: code, title: "Mostly clear", symbolName: "sun.max.fill", theme: .clear)
        case 2:
            condition = WeatherCondition(code: code, title: "Partly cloudy", symbolName: "cloud.sun.fill", theme: .cloudy)
        case 3:
            condition = WeatherCondition(code: code, title: "Overcast", symbolName: "cloud.fill", theme: .cloudy)
        case 45, 48:
            condition = WeatherCondition(code: code, title: "Fog", symbolName: "cloud.fog.fill", theme: .fog)
        case 51, 53, 55:
            condition = WeatherCondition(code: code, title: "Drizzle", symbolName: "cloud.drizzle.fill", theme: .rain)
        case 56, 57, 66, 67:
            condition = WeatherCondition(code: code, title: "Freezing rain", symbolName: "cloud.sleet.fill", theme: .snow)
        case 61:
            condition = WeatherCondition(code: code, title: "Light rain", symbolName: "cloud.rain.fill", theme: .rain)
        case 63:
            condition = WeatherCondition(code: code, title: "Rain", symbolName: "cloud.rain.fill", theme: .rain)
        case 65:
            condition = WeatherCondition(code: code, title: "Heavy rain", symbolName: "cloud.heavyrain.fill", theme: .rain)
        case 71:
            condition = WeatherCondition(code: code, title: "Light snow", symbolName: "snowflake", theme: .snow)
        case 73, 75, 77:
            condition = WeatherCondition(code: code, title: "Snow", symbolName: "snowflake", theme: .snow)
        case 80, 81:
            condition = WeatherCondition(code: code, title: "Rain showers", symbolName: "cloud.rain.fill", theme: .rain)
        case 82:
            condition = WeatherCondition(code: code, title: "Heavy showers", symbolName: "cloud.heavyrain.fill", theme: .storm)
        case 85, 86:
            condition = WeatherCondition(code: code, title: "Snow showers", symbolName: "cloud.snow.fill", theme: .snow)
        case 95:
            condition = WeatherCondition(code: code, title: "Thunderstorm", symbolName: "cloud.bolt.rain.fill", theme: .storm)
        case 96, 99:
            condition = WeatherCondition(code: code, title: "Storm with hail", symbolName: "cloud.hail.fill", theme: .storm)
        default:
            condition = WeatherCondition(code: code, title: "Fresh forecast", symbolName: "sun.max.fill", theme: .clear)
        }

        if !isDay, condition.theme == .clear || condition.theme == .cloudy {
            return WeatherCondition(
                code: condition.code,
                title: condition.title,
                symbolName: condition.theme == .clear ? "moon.stars.fill" : "cloud.moon.fill",
                theme: .night
            )
        }

        return condition
    }
}
