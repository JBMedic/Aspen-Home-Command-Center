import Foundation

struct ForecastResponse: Decodable {
    var latitude: Double
    var longitude: Double
    var timezone: String
    var current: CurrentWeather
    var hourly: HourlyForecast
    var daily: DailyForecast

    var currentCondition: WeatherCondition {
        WeatherCondition.resolve(code: current.weatherCode, isDay: current.isDay == 1)
    }

    func allHourlyEntries() -> [HourlyForecastEntry] {
        let count = hourlyEntryCount
        guard count > 0 else { return [] }

        var entries: [HourlyForecastEntry] = []
        entries.reserveCapacity(count)

        for index in 0..<count {
            if let entry = hourlyEntry(at: index) {
                entries.append(entry)
            }
        }

        return entries
    }

    func historicalHourlyEntries(limit: Int? = nil) -> [HourlyForecastEntry] {
        let count = hourlyEntryCount
        guard count > 0 else { return [] }

        var entries: [HourlyForecastEntry] = []
        entries.reserveCapacity(limit ?? count)

        for index in stride(from: count - 1, through: 0, by: -1) {
            guard hourly.time[index] < current.time else { continue }
            guard let entry = hourlyEntry(at: index) else { continue }
            entries.append(entry)

            if let limit, entries.count >= limit {
                break
            }
        }

        return entries
    }

    func hourlyEntries(limit: Int = 24) -> [HourlyForecastEntry] {
        let count = hourlyEntryCount
        guard count > 0 else { return [] }

        let startIndex = hourly.time.firstIndex { $0 >= current.time } ?? 0
        let safeStart = min(startIndex, count - 1)
        let endIndex = min(count, safeStart + limit)
        var entries: [HourlyForecastEntry] = []
        entries.reserveCapacity(max(0, endIndex - safeStart))

        for index in safeStart..<endIndex {
            if let entry = hourlyEntry(at: index) {
                entries.append(entry)
            }
        }

        return entries
    }

    func dailyEntries() -> [DailyForecastEntry] {
        let count = dailyEntryCount
        guard count > 0 else { return [] }

        var entries: [DailyForecastEntry] = []
        entries.reserveCapacity(count)
        let currentDate = String(current.time.prefix(10))

        for index in 0..<count {
            guard daily.time[index] >= currentDate else { continue }
            if let entry = dailyEntry(at: index) {
                entries.append(entry)
            }
        }

        return entries
    }

    private var hourlyEntryCount: Int {
        var count = hourly.time.count
        count = min(count, hourly.temperature.count)
        count = min(count, hourly.apparentTemperature.count)
        count = min(count, hourly.precipitationProbability.count)
        count = min(count, hourly.precipitation.count)
        count = min(count, hourly.rain.count)
        count = min(count, hourly.showers.count)
        count = min(count, hourly.snowfall.count)
        count = min(count, hourly.snowDepth.count)
        count = min(count, hourly.weatherCode.count)
        count = min(count, hourly.cloudCover.count)
        count = min(count, hourly.windSpeed.count)
        count = min(count, hourly.relativeHumidity.count)
        count = min(count, hourly.dewPoint.count)
        count = min(count, hourly.visibility.count)
        count = min(count, hourly.uvIndex.count)
        count = min(count, hourly.isDay.count)
        return count
    }

    private var dailyEntryCount: Int {
        var count = daily.time.count
        count = min(count, daily.weatherCode.count)
        count = min(count, daily.temperatureMax.count)
        count = min(count, daily.temperatureMin.count)
        count = min(count, daily.apparentTemperatureMax.count)
        count = min(count, daily.apparentTemperatureMin.count)
        count = min(count, daily.precipitationProbabilityMax.count)
        count = min(count, daily.precipitationSum.count)
        count = min(count, daily.uvIndexMax.count)
        count = min(count, daily.windSpeedMax.count)
        count = min(count, daily.sunrise.count)
        count = min(count, daily.sunset.count)
        count = min(count, daily.daylightDuration.count)
        count = min(count, daily.sunshineDuration.count)
        count = min(count, daily.rainSum.count)
        count = min(count, daily.showersSum.count)
        count = min(count, daily.snowfallSum.count)
        count = min(count, daily.precipitationHours.count)
        return count
    }

    private func hourlyEntry(at index: Int) -> HourlyForecastEntry? {
        guard let temperature = hourly.temperature[index],
              let apparentTemperature = hourly.apparentTemperature[index],
              let precipitationProbability = hourly.precipitationProbability[index],
              let precipitation = hourly.precipitation[index],
              let rain = hourly.rain[index],
              let showers = hourly.showers[index],
              let snowfall = hourly.snowfall[index],
              let weatherCode = hourly.weatherCode[index],
              let cloudCover = hourly.cloudCover[index],
              let windSpeed = hourly.windSpeed[index],
              let relativeHumidity = hourly.relativeHumidity[index],
              let dewPoint = hourly.dewPoint[index],
              let visibility = hourly.visibility[index],
              let uvIndex = hourly.uvIndex[index],
              let isDay = hourly.isDay[index] else {
            return nil
        }

        return HourlyForecastEntry(
            time: hourly.time[index],
            temperature: temperature,
            apparentTemperature: apparentTemperature,
            precipitationProbability: precipitationProbability,
            precipitation: precipitation,
            rain: rain,
            showers: showers,
            snowfall: snowfall,
            snowDepth: hourly.snowDepth[index],
            weatherCode: weatherCode,
            cloudCover: cloudCover,
            windSpeed: windSpeed,
            relativeHumidity: relativeHumidity,
            dewPoint: dewPoint,
            visibility: visibility,
            uvIndex: uvIndex,
            isDay: isDay == 1
        )
    }

    private func dailyEntry(at index: Int) -> DailyForecastEntry? {
        guard let weatherCode = daily.weatherCode[index],
              let temperatureMax = daily.temperatureMax[index],
              let temperatureMin = daily.temperatureMin[index],
              let apparentTemperatureMax = daily.apparentTemperatureMax[index],
              let apparentTemperatureMin = daily.apparentTemperatureMin[index],
              let precipitationProbabilityMax = daily.precipitationProbabilityMax[index],
              let precipitationSum = daily.precipitationSum[index],
              let uvIndexMax = daily.uvIndexMax[index],
              let windSpeedMax = daily.windSpeedMax[index],
              let sunrise = daily.sunrise[index],
              let sunset = daily.sunset[index],
              let daylightDuration = daily.daylightDuration[index],
              let sunshineDuration = daily.sunshineDuration[index],
              let rainSum = daily.rainSum[index],
              let showersSum = daily.showersSum[index],
              let snowfallSum = daily.snowfallSum[index],
              let precipitationHours = daily.precipitationHours[index] else {
            return nil
        }

        return DailyForecastEntry(
            time: daily.time[index],
            weatherCode: weatherCode,
            temperatureMax: temperatureMax,
            temperatureMin: temperatureMin,
            apparentTemperatureMax: apparentTemperatureMax,
            apparentTemperatureMin: apparentTemperatureMin,
            precipitationProbabilityMax: precipitationProbabilityMax,
            precipitationSum: precipitationSum,
            uvIndexMax: uvIndexMax,
            windSpeedMax: windSpeedMax,
            sunrise: sunrise,
            sunset: sunset,
            daylightDuration: daylightDuration,
            sunshineDuration: sunshineDuration,
            rainSum: rainSum,
            showersSum: showersSum,
            snowfallSum: snowfallSum,
            precipitationHours: precipitationHours
        )
    }
}

struct CurrentWeather: Decodable {
    var time: String
    var temperature: Double
    var relativeHumidity: Double
    var apparentTemperature: Double
    var isDay: Int
    var precipitation: Double
    var rain: Double
    var showers: Double
    var snowfall: Double
    var weatherCode: Int
    var cloudCover: Double
    var pressure: Double
    var surfacePressure: Double
    var windSpeed: Double
    var windDirection: Double
    var windGusts: Double

    enum CodingKeys: String, CodingKey {
        case time
        case temperature = "temperature_2m"
        case relativeHumidity = "relative_humidity_2m"
        case apparentTemperature = "apparent_temperature"
        case isDay = "is_day"
        case precipitation
        case rain
        case showers
        case snowfall
        case weatherCode = "weather_code"
        case cloudCover = "cloud_cover"
        case pressure = "pressure_msl"
        case surfacePressure = "surface_pressure"
        case windSpeed = "wind_speed_10m"
        case windDirection = "wind_direction_10m"
        case windGusts = "wind_gusts_10m"
    }
}

struct HourlyForecast: Decodable {
    var time: [String]
    var temperature: [Double?]
    var apparentTemperature: [Double?]
    var precipitationProbability: [Double?]
    var precipitation: [Double?]
    var rain: [Double?]
    var showers: [Double?]
    var snowfall: [Double?]
    var snowDepth: [Double?]
    var weatherCode: [Int?]
    var cloudCover: [Double?]
    var windSpeed: [Double?]
    var relativeHumidity: [Double?]
    var dewPoint: [Double?]
    var visibility: [Double?]
    var uvIndex: [Double?]
    var isDay: [Int?]

    enum CodingKeys: String, CodingKey {
        case time
        case temperature = "temperature_2m"
        case apparentTemperature = "apparent_temperature"
        case precipitationProbability = "precipitation_probability"
        case precipitation
        case rain
        case showers
        case snowfall
        case snowDepth = "snow_depth"
        case weatherCode = "weather_code"
        case cloudCover = "cloud_cover"
        case windSpeed = "wind_speed_10m"
        case relativeHumidity = "relative_humidity_2m"
        case dewPoint = "dew_point_2m"
        case visibility
        case uvIndex = "uv_index"
        case isDay = "is_day"
    }
}

struct DailyForecast: Decodable {
    var time: [String]
    var weatherCode: [Int?]
    var temperatureMax: [Double?]
    var temperatureMin: [Double?]
    var apparentTemperatureMax: [Double?]
    var apparentTemperatureMin: [Double?]
    var precipitationProbabilityMax: [Double?]
    var precipitationSum: [Double?]
    var sunrise: [String?]
    var sunset: [String?]
    var uvIndexMax: [Double?]
    var windSpeedMax: [Double?]
    var daylightDuration: [Double?]
    var sunshineDuration: [Double?]
    var rainSum: [Double?]
    var showersSum: [Double?]
    var snowfallSum: [Double?]
    var precipitationHours: [Double?]

    enum CodingKeys: String, CodingKey {
        case time
        case weatherCode = "weather_code"
        case temperatureMax = "temperature_2m_max"
        case temperatureMin = "temperature_2m_min"
        case apparentTemperatureMax = "apparent_temperature_max"
        case apparentTemperatureMin = "apparent_temperature_min"
        case precipitationProbabilityMax = "precipitation_probability_max"
        case precipitationSum = "precipitation_sum"
        case sunrise
        case sunset
        case uvIndexMax = "uv_index_max"
        case windSpeedMax = "wind_speed_10m_max"
        case daylightDuration = "daylight_duration"
        case sunshineDuration = "sunshine_duration"
        case rainSum = "rain_sum"
        case showersSum = "showers_sum"
        case snowfallSum = "snowfall_sum"
        case precipitationHours = "precipitation_hours"
    }
}

struct HourlyForecastEntry: Identifiable {
    var id: String { time }
    var time: String
    var temperature: Double
    var apparentTemperature: Double
    var precipitationProbability: Double
    var precipitation: Double
    var rain: Double
    var showers: Double
    var snowfall: Double
    var snowDepth: Double?
    var weatherCode: Int
    var cloudCover: Double
    var windSpeed: Double
    var relativeHumidity: Double
    var dewPoint: Double
    var visibility: Double
    var uvIndex: Double
    var isDay: Bool

    var condition: WeatherCondition {
        WeatherCondition.resolve(code: weatherCode, isDay: isDay)
    }
}

struct DailyForecastEntry: Identifiable {
    var id: String { time }
    var time: String
    var weatherCode: Int
    var temperatureMax: Double
    var temperatureMin: Double
    var apparentTemperatureMax: Double
    var apparentTemperatureMin: Double
    var precipitationProbabilityMax: Double
    var precipitationSum: Double
    var uvIndexMax: Double
    var windSpeedMax: Double
    var sunrise: String
    var sunset: String
    var daylightDuration: Double
    var sunshineDuration: Double
    var rainSum: Double
    var showersSum: Double
    var snowfallSum: Double
    var precipitationHours: Double

    var condition: WeatherCondition {
        WeatherCondition.resolve(code: weatherCode)
    }
}
