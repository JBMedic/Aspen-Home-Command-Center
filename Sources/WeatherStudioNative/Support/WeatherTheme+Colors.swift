import SwiftUI

extension WeatherCondition.Theme {
    var gradientColors: [Color] {
        switch self {
        case .clear:
            [Color(red: 0.49, green: 0.76, blue: 0.89), Color(red: 0.99, green: 0.70, blue: 0.38)]
        case .cloudy:
            [Color(red: 0.57, green: 0.66, blue: 0.70), Color(red: 0.80, green: 0.78, blue: 0.67)]
        case .fog:
            [Color(red: 0.67, green: 0.73, blue: 0.74), Color(red: 0.86, green: 0.85, blue: 0.78)]
        case .rain:
            [Color(red: 0.36, green: 0.52, blue: 0.62), Color(red: 0.42, green: 0.69, blue: 0.70)]
        case .snow:
            [Color(red: 0.68, green: 0.78, blue: 0.88), Color(red: 0.91, green: 0.93, blue: 0.88)]
        case .storm:
            [Color(red: 0.24, green: 0.31, blue: 0.38), Color(red: 0.54, green: 0.49, blue: 0.39)]
        case .night:
            [Color(red: 0.08, green: 0.15, blue: 0.24), Color(red: 0.18, green: 0.30, blue: 0.39)]
        }
    }

    var accentColor: Color {
        switch self {
        case .clear:
            Color(red: 0.90, green: 0.45, blue: 0.18)
        case .cloudy, .fog:
            Color(red: 0.31, green: 0.45, blue: 0.47)
        case .rain:
            Color(red: 0.14, green: 0.48, blue: 0.62)
        case .snow:
            Color(red: 0.34, green: 0.55, blue: 0.66)
        case .storm:
            Color(red: 0.94, green: 0.72, blue: 0.28)
        case .night:
            Color(red: 0.57, green: 0.82, blue: 0.92)
        }
    }
}
