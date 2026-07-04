import Foundation

enum TemperatureUnit: String, Codable, CaseIterable, Identifiable {
    case fahrenheit
    case celsius

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fahrenheit: "Fahrenheit"
        case .celsius: "Celsius"
        }
    }

    var shortTitle: String {
        switch self {
        case .fahrenheit: "F"
        case .celsius: "C"
        }
    }

    var symbol: String {
        switch self {
        case .fahrenheit: "°F"
        case .celsius: "°C"
        }
    }

    var apiTemperatureUnit: String {
        switch self {
        case .fahrenheit: "fahrenheit"
        case .celsius: "celsius"
        }
    }

    var apiWindSpeedUnit: String {
        switch self {
        case .fahrenheit: "mph"
        case .celsius: "kmh"
        }
    }

    var apiPrecipitationUnit: String {
        switch self {
        case .fahrenheit: "inch"
        case .celsius: "mm"
        }
    }

    var windDisplayUnit: String {
        switch self {
        case .fahrenheit: "mph"
        case .celsius: "km/h"
        }
    }

    var precipitationDisplayUnit: String {
        switch self {
        case .fahrenheit: "in"
        case .celsius: "mm"
        }
    }

    var snowfallDisplayUnit: String {
        switch self {
        case .fahrenheit: "in"
        case .celsius: "cm"
        }
    }

    var snowDepthDisplayUnit: String {
        switch self {
        case .fahrenheit: "ft"
        case .celsius: "m"
        }
    }
}
