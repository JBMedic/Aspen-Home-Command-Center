import Foundation

struct WeatherPlace: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var admin1: String?
    var county: String? = nil
    var country: String?
    var latitude: Double
    var longitude: Double
    var timezone: String?
    var postalCode: String? = nil

    var displayName: String { name }

    var subtitle: String {
        let locationParts = [county, admin1, country]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if let postalCode, !postalCode.isEmpty, !locationParts.isEmpty {
            return "ZIP \(postalCode) · \(locationParts.joined(separator: ", "))"
        }

        if locationParts.isEmpty {
            return coordinateLabel
        }

        return locationParts.joined(separator: ", ")
    }

    var shouldShowCoordinateDetail: Bool {
        id.hasPrefix("current-")
    }

    var needsCurrentLocationMetadata: Bool {
        shouldShowCoordinateDetail && name == "Current Location"
    }

    var coordinateLabel: String {
        String(format: "%.2f, %.2f", latitude, longitude)
    }

    static let chicago = WeatherPlace(
        id: "4887398",
        name: "Chicago",
        admin1: "Illinois",
        country: "United States",
        latitude: 41.85003,
        longitude: -87.65005,
        timezone: "America/Chicago"
    )

    static let worldCities: [WeatherPlace] = [
        .chicago,
        WeatherPlace(id: "5128581", name: "New York", admin1: "New York", country: "United States", latitude: 40.71427, longitude: -74.00597, timezone: "America/New_York"),
        WeatherPlace(id: "2643743", name: "London", admin1: "England", country: "United Kingdom", latitude: 51.50853, longitude: -0.12574, timezone: "Europe/London"),
        WeatherPlace(id: "1850147", name: "Tokyo", admin1: "Tokyo", country: "Japan", latitude: 35.6895, longitude: 139.69171, timezone: "Asia/Tokyo"),
        WeatherPlace(id: "292223", name: "Dubai", admin1: "Dubai", country: "United Arab Emirates", latitude: 25.07725, longitude: 55.30927, timezone: "Asia/Dubai"),
        WeatherPlace(id: "2147714", name: "Sydney", admin1: "New South Wales", country: "Australia", latitude: -33.86785, longitude: 151.20732, timezone: "Australia/Sydney"),
        WeatherPlace(id: "3451190", name: "Rio de Janeiro", admin1: "Rio de Janeiro", country: "Brazil", latitude: -22.90642, longitude: -43.18223, timezone: "America/Sao_Paulo"),
        WeatherPlace(id: "184745", name: "Nairobi", admin1: "Nairobi Area", country: "Kenya", latitude: -1.28333, longitude: 36.81667, timezone: "Africa/Nairobi"),
        WeatherPlace(id: "3413829", name: "Reykjavik", admin1: "Capital Region", country: "Iceland", latitude: 64.13548, longitude: -21.89541, timezone: "Atlantic/Reykjavik"),
        WeatherPlace(id: "1880252", name: "Singapore", admin1: nil, country: "Singapore", latitude: 1.28967, longitude: 103.85007, timezone: "Asia/Singapore"),
        WeatherPlace(id: "3369157", name: "Cape Town", admin1: "Western Cape", country: "South Africa", latitude: -33.92584, longitude: 18.42322, timezone: "Africa/Johannesburg"),
        WeatherPlace(id: "3530597", name: "Mexico City", admin1: "Mexico City", country: "Mexico", latitude: 19.42847, longitude: -99.12766, timezone: "America/Mexico_City")
    ]

    static func current(latitude: Double, longitude: Double) -> WeatherPlace {
        WeatherPlace(
            id: "current-\(Int(latitude * 1000))-\(Int(longitude * 1000))",
            name: "Current Location",
            admin1: nil,
            country: nil,
            latitude: latitude,
            longitude: longitude,
            timezone: "auto"
        )
    }

    static func current(
        latitude: Double,
        longitude: Double,
        city: String?,
        county: String?,
        state: String?,
        country: String?
    ) -> WeatherPlace {
        let fallbackName = city ?? county ?? "Current Location"

        return WeatherPlace(
            id: "current-\(Int(latitude * 1000))-\(Int(longitude * 1000))",
            name: fallbackName,
            admin1: state,
            county: county,
            country: country,
            latitude: latitude,
            longitude: longitude,
            timezone: "auto"
        )
    }
}

struct GeocodingResponse: Decodable {
    var results: [GeocodingResult]?
}

struct GeocodingResult: Decodable, Identifiable {
    var id: Int
    var name: String
    var latitude: Double
    var longitude: Double
    var admin1: String?
    var country: String?
    var timezone: String?

    var place: WeatherPlace {
        WeatherPlace(
            id: String(id),
            name: name,
            admin1: admin1,
            country: country,
            latitude: latitude,
            longitude: longitude,
            timezone: timezone
        )
    }
}
