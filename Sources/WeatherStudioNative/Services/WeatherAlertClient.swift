import Foundation

enum WeatherAlertClientError: LocalizedError {
    case unsupportedRegion
    case invalidURL
    case badStatus(Int)

    var errorDescription: String? {
        switch self {
        case .unsupportedRegion:
            "NWS severe alerts cover U.S. locations only."
        case .invalidURL:
            "Could not build the severe alert request."
        case .badStatus(let code):
            "Severe alert feed returned status \(code)."
        }
    }
}

final class WeatherAlertClient {
    private let decoder = JSONDecoder()

    func fetchAlerts(for place: WeatherPlace) async throws -> [WeatherAlertFeature] {
        guard place.isLikelyUnitedStatesPoint else {
            throw WeatherAlertClientError.unsupportedRegion
        }

        var components = URLComponents(string: "https://api.weather.gov/alerts")
        components?.queryItems = [
            URLQueryItem(name: "point", value: "\(place.latitude),\(place.longitude)"),
            URLQueryItem(name: "status", value: "actual"),
            URLQueryItem(name: "message_type", value: "alert")
        ]

        guard let url = components?.url else { throw WeatherAlertClientError.invalidURL }

        var request = URLRequest(url: url)
        request.setValue("WeatherStudioNative/0.1 (local macOS app)", forHTTPHeaderField: "User-Agent")
        request.setValue("application/geo+json", forHTTPHeaderField: "Accept")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw WeatherClientError.service("Severe alert response was not HTTP.")
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            throw WeatherAlertClientError.badStatus(httpResponse.statusCode)
        }

        return try decoder.decode(WeatherAlertCollection.self, from: data).features
    }
}

private extension WeatherPlace {
    var isLikelyUnitedStatesPoint: Bool {
        if country == "United States" { return true }

        let inContinentalUS = (24.0...50.0).contains(latitude) && longitude >= -125.0 && longitude <= -66.0
        let inAlaska = (51.0...72.0).contains(latitude) && longitude >= -180.0 && longitude <= -129.0
        let inHawaii = (18.0...23.0).contains(latitude) && longitude >= -161.0 && longitude <= -154.0
        let inPuertoRico = (17.0...19.0).contains(latitude) && longitude >= -68.0 && longitude <= -65.0

        return inContinentalUS || inAlaska || inHawaii || inPuertoRico
    }
}
