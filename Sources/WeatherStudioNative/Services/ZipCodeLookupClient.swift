import Foundation

enum ZipCodeLookupError: LocalizedError {
    case invalidZip
    case invalidURL
    case notFound(String)
    case badStatus(Int)

    var errorDescription: String? {
        switch self {
        case .invalidZip:
            "Enter a 5-digit U.S. ZIP code."
        case .invalidURL:
            "Could not build the ZIP lookup request."
        case .notFound(let zip):
            "No city found for ZIP \(zip)."
        case .badStatus(let code):
            "ZIP lookup returned status \(code)."
        }
    }
}

final class ZipCodeLookupClient {
    private let decoder = JSONDecoder()

    func lookupUSZip(query: String) async throws -> [WeatherPlace] {
        guard let zip = Self.usZipCode(from: query) else {
            throw ZipCodeLookupError.invalidZip
        }

        guard let url = URL(string: "https://api.zippopotam.us/us/\(zip)") else {
            throw ZipCodeLookupError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue("WeatherStudioNative/0.1 (local macOS app)", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw WeatherClientError.service("ZIP lookup response was not HTTP.")
        }

        if httpResponse.statusCode == 404 {
            throw ZipCodeLookupError.notFound(zip)
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            throw ZipCodeLookupError.badStatus(httpResponse.statusCode)
        }

        return try decoder.decode(ZipCodeLookupResponse.self, from: data).weatherPlaces
    }

    static func usZipCode(from query: String) -> String? {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let digits = trimmed.filter(\.isNumber)

        guard digits.count == 5, trimmed.allSatisfy({ $0.isNumber || $0.isWhitespace }) else {
            return nil
        }

        return String(digits)
    }
}
