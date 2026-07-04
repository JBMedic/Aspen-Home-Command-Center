import Foundation

struct ClimateProjectionResponse: Decodable {
    var daily: ClimateDaily
}

struct ClimateDaily: Decodable {
    var time: [String]
    var temperatureMean: [Double]
    var temperatureMax: [Double]
    var temperatureMin: [Double]
    var precipitationSum: [Double]

    enum CodingKeys: String, CodingKey {
        case time
        case temperatureMean = "temperature_2m_mean"
        case temperatureMax = "temperature_2m_max"
        case temperatureMin = "temperature_2m_min"
        case precipitationSum = "precipitation_sum"
    }
}

struct ClimateSummary: Identifiable {
    var place: WeatherPlace
    var unit: TemperatureUnit
    var modelName: String
    var startDate: String
    var endDate: String
    var averageTemperature: Double
    var hottestTemperature: Double
    var hottestDate: String
    var coldestTemperature: Double
    var coldestDate: String
    var precipitationTotal: Double
    var hotDays: Int
    var freezeDays: Int

    var id: String { "\(place.id)-\(modelName)-\(startDate)" }

    var yearLabel: String {
        String(startDate.prefix(4))
    }

    static func build(
        place: WeatherPlace,
        unit: TemperatureUnit,
        modelName: String,
        startDate: String,
        endDate: String,
        daily: ClimateDaily
    ) -> ClimateSummary {
        let meanValues = daily.temperatureMean
        let maxValues = daily.temperatureMax
        let minValues = daily.temperatureMin
        let precipValues = daily.precipitationSum
        let average = meanValues.isEmpty ? 0 : meanValues.reduce(0, +) / Double(meanValues.count)

        let hottest = maxValues.enumerated().max(by: { $0.element < $1.element })
        let coldest = minValues.enumerated().min(by: { $0.element < $1.element })
        let hotThreshold = unit == .fahrenheit ? 90.0 : 32.0
        let freezeThreshold = unit == .fahrenheit ? 32.0 : 0.0

        return ClimateSummary(
            place: place,
            unit: unit,
            modelName: modelName,
            startDate: startDate,
            endDate: endDate,
            averageTemperature: average,
            hottestTemperature: hottest?.element ?? 0,
            hottestDate: hottest.flatMap { daily.time[safe: $0.offset] } ?? startDate,
            coldestTemperature: coldest?.element ?? 0,
            coldestDate: coldest.flatMap { daily.time[safe: $0.offset] } ?? startDate,
            precipitationTotal: precipValues.reduce(0, +),
            hotDays: maxValues.filter { $0 >= hotThreshold }.count,
            freezeDays: minValues.filter { $0 <= freezeThreshold }.count
        )
    }
}

extension Collection {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
