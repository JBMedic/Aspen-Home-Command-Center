import Foundation

enum WeatherClientError: LocalizedError {
    case invalidURL
    case emptySearch
    case service(String)
    case badStatus(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            "Could not build the weather request."
        case .emptySearch:
            "Type a city, address, or ZIP code to search."
        case .service(let message):
            message
        case .badStatus(let code):
            "Weather service returned status \(code)."
        }
    }
}

struct OpenMeteoErrorResponse: Decodable {
    var error: Bool?
    var reason: String?
}

final class OpenMeteoClient {
    private let climateModelName = "EC_Earth3P_HR"
    private let decoder = JSONDecoder()

    func searchLocations(query: String) async throws -> [WeatherPlace] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else { throw WeatherClientError.emptySearch }

        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
        components?.queryItems = [
            URLQueryItem(name: "name", value: trimmedQuery),
            URLQueryItem(name: "count", value: "8"),
            URLQueryItem(name: "language", value: "en"),
            URLQueryItem(name: "format", value: "json")
        ]

        guard let url = components?.url else { throw WeatherClientError.invalidURL }
        let response = try await decoded(GeocodingResponse.self, from: url)
        return (response.results ?? []).map(\.place)
    }

    func fetchForecast(for place: WeatherPlace, unit: TemperatureUnit) async throws -> ForecastResponse {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = forecastQueryItems(
            latitude: String(place.latitude),
            longitude: String(place.longitude),
            timezone: place.timezone ?? "auto",
            unit: unit,
            includeHistory: true
        )

        guard let url = components?.url else { throw WeatherClientError.invalidURL }
        return try await decoded(ForecastResponse.self, from: url)
    }

    func fetchForecasts(for places: [WeatherPlace], unit: TemperatureUnit) async throws -> [String: ForecastResponse] {
        guard !places.isEmpty else { return [:] }

        if places.count == 1 {
            return [places[0].id: try await fetchForecast(for: places[0], unit: unit)]
        }

        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = forecastQueryItems(
            latitude: places.map { String($0.latitude) }.joined(separator: ","),
            longitude: places.map { String($0.longitude) }.joined(separator: ","),
            timezone: "auto",
            unit: unit,
            includeHistory: false
        )

        guard let url = components?.url else { throw WeatherClientError.invalidURL }
        let responses = try await decoded([ForecastResponse].self, from: url)
        var mappedForecasts: [String: ForecastResponse] = [:]

        for (index, place) in places.enumerated() where index < responses.count {
            mappedForecasts[place.id] = responses[index]
        }

        return mappedForecasts
    }

    func fetchClimateSummary(for place: WeatherPlace, unit: TemperatureUnit) async throws -> ClimateSummary {
        let startDate = "2035-01-01"
        let endDate = "2035-12-31"
        var components = URLComponents(string: "https://climate-api.open-meteo.com/v1/climate")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(place.latitude)),
            URLQueryItem(name: "longitude", value: String(place.longitude)),
            URLQueryItem(name: "start_date", value: startDate),
            URLQueryItem(name: "end_date", value: endDate),
            URLQueryItem(name: "models", value: climateModelName),
            URLQueryItem(
                name: "daily",
                value: [
                    "temperature_2m_mean",
                    "temperature_2m_max",
                    "temperature_2m_min",
                    "precipitation_sum"
                ].joined(separator: ",")
            ),
            URLQueryItem(name: "temperature_unit", value: unit.apiTemperatureUnit),
            URLQueryItem(name: "wind_speed_unit", value: unit.apiWindSpeedUnit),
            URLQueryItem(name: "precipitation_unit", value: unit.apiPrecipitationUnit)
        ]

        guard let url = components?.url else { throw WeatherClientError.invalidURL }
        let response = try await decoded(ClimateProjectionResponse.self, from: url)

        return ClimateSummary.build(
            place: place,
            unit: unit,
            modelName: climateModelName,
            startDate: startDate,
            endDate: endDate,
            daily: response.daily
        )
    }

    private func forecastQueryItems(
        latitude: String,
        longitude: String,
        timezone: String,
        unit: TemperatureUnit,
        includeHistory: Bool
    ) -> [URLQueryItem] {
        var items = [
            URLQueryItem(name: "latitude", value: latitude),
            URLQueryItem(name: "longitude", value: longitude),
            URLQueryItem(
                name: "current",
                value: [
                    "temperature_2m",
                    "relative_humidity_2m",
                    "apparent_temperature",
                    "is_day",
                    "precipitation",
                    "rain",
                    "showers",
                    "snowfall",
                    "weather_code",
                    "cloud_cover",
                    "pressure_msl",
                    "surface_pressure",
                    "wind_speed_10m",
                    "wind_direction_10m",
                    "wind_gusts_10m"
                ].joined(separator: ",")
            ),
            URLQueryItem(
                name: "hourly",
                value: [
                    "temperature_2m",
                    "apparent_temperature",
                    "dew_point_2m",
                    "precipitation_probability",
                    "precipitation",
                    "rain",
                    "showers",
                    "snowfall",
                    "snow_depth",
                    "weather_code",
                    "cloud_cover",
                    "wind_speed_10m",
                    "relative_humidity_2m",
                    "visibility",
                    "uv_index",
                    "is_day"
                ].joined(separator: ",")
            ),
            URLQueryItem(
                name: "daily",
                value: [
                    "weather_code",
                    "temperature_2m_max",
                    "temperature_2m_min",
                    "apparent_temperature_max",
                    "apparent_temperature_min",
                    "precipitation_probability_max",
                    "precipitation_sum",
                    "rain_sum",
                    "showers_sum",
                    "snowfall_sum",
                    "precipitation_hours",
                    "sunrise",
                    "sunset",
                    "uv_index_max",
                    "wind_speed_10m_max",
                    "daylight_duration",
                    "sunshine_duration"
                ].joined(separator: ",")
            ),
            URLQueryItem(name: "temperature_unit", value: unit.apiTemperatureUnit),
            URLQueryItem(name: "wind_speed_unit", value: unit.apiWindSpeedUnit),
            URLQueryItem(name: "precipitation_unit", value: unit.apiPrecipitationUnit),
            URLQueryItem(name: "timezone", value: timezone),
            URLQueryItem(name: "forecast_days", value: "7")
        ]

        if includeHistory {
            items.append(URLQueryItem(name: "past_days", value: "92"))
        }

        return items
    }

    private func decoded<T: Decodable>(_ type: T.Type, from url: URL) async throws -> T {
        let (data, response) = try await URLSession.shared.data(from: url)

        if let apiError = try? decoder.decode(OpenMeteoErrorResponse.self, from: data),
           apiError.error == true {
            throw WeatherClientError.service(apiError.reason ?? "Weather service reported an error.")
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw WeatherClientError.service("Weather service response was not HTTP.")
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            throw WeatherClientError.badStatus(httpResponse.statusCode)
        }

        return try decoder.decode(T.self, from: data)
    }
}
