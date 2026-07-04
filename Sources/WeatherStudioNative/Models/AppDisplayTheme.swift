import SwiftUI

enum AppDisplayTheme: String, Codable, CaseIterable, Identifiable {
    case regular
    case military

    var id: String { rawValue }

    var title: String {
        switch self {
        case .regular: "Regular"
        case .military: "Military"
        }
    }

    var shortTitle: String {
        switch self {
        case .regular: "Regular"
        case .military: "Military"
        }
    }

    var symbolName: String {
        switch self {
        case .regular: "sun.max.fill"
        case .military: "scope"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .regular: nil
        case .military: .dark
        }
    }

    func backgroundColors(for condition: WeatherCondition) -> [Color] {
        switch self {
        case .regular:
            condition.theme.gradientColors.map { $0.opacity(0.38) }
        case .military:
            [
                Color(red: 0.02, green: 0.07, blue: 0.04),
                Color(red: 0.04, green: 0.16, blue: 0.08),
                Color(red: 0.10, green: 0.22, blue: 0.12)
            ]
        }
    }

    var accentColor: Color {
        switch self {
        case .regular: .accentColor
        case .military: Color(red: 0.46, green: 1.0, blue: 0.43)
        }
    }

    var panelStroke: Color {
        switch self {
        case .regular: Color.secondary.opacity(0.16)
        case .military: Color(red: 0.46, green: 1.0, blue: 0.43).opacity(0.28)
        }
    }
}
