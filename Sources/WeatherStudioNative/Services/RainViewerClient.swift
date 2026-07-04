import Foundation

final class RainViewerClient {
    private let decoder = JSONDecoder()

    func fetchRadarCatalog() async throws -> RadarCatalog {
        guard let url = URL(string: "https://api.rainviewer.com/public/weather-maps.json") else {
            throw WeatherClientError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw WeatherClientError.service("Radar service response was not HTTP.")
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            throw WeatherClientError.badStatus(httpResponse.statusCode)
        }

        let decoded = try decoder.decode(RainViewerResponse.self, from: data)
        return RadarCatalog(host: decoded.host, frames: decoded.radar.past)
    }
}
