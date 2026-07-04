import Foundation

enum WeatherFormatters {
    static func rounded(_ value: Double) -> String {
        String(Int(value.rounded()))
    }

    static func visibility(_ value: Double, unit: TemperatureUnit) -> String {
        switch unit {
        case .fahrenheit:
            return "\(String(format: "%.1f", value / 5280)) mi"
        case .celsius:
            return "\(String(format: "%.1f", value / 1000)) km"
        }
    }

    static func durationHours(_ seconds: Double) -> String {
        let hours = seconds / 3600
        return "\(String(format: "%.1f", hours)) hr"
    }

    static func eventAmount(_ value: Double, unitLabel: String) -> String {
        if value >= 10 {
            return "\(String(format: "%.0f", value)) \(unitLabel)"
        }

        if value >= 1 {
            return "\(String(format: "%.1f", value)) \(unitLabel)"
        }

        return "\(String(format: "%.2f", value)) \(unitLabel)"
    }

    static func eventTimeLabel(fromDateTime value: String) -> String {
        guard let date = dateTime(from: value) else { return value }
        return relativeHourLabel(for: date)
    }

    static func alertTimeLabel(fromISO8601 value: String?) -> String {
        guard let value,
              let date = ISO8601DateFormatter().date(from: value) else {
            return "time unavailable"
        }

        return relativeHourLabel(for: date)
    }

    private static func relativeHourLabel(for date: Date) -> String {
        let calendar = Calendar.current
        let timeFormatter = DateFormatter()
        timeFormatter.locale = .current
        timeFormatter.dateFormat = "h a"

        if calendar.isDateInToday(date) {
            return "Today \(timeFormatter.string(from: date))"
        }

        if calendar.isDateInYesterday(date) {
            return "Yesterday \(timeFormatter.string(from: date))"
        }

        let dateFormatter = DateFormatter()
        dateFormatter.locale = .current
        dateFormatter.dateFormat = "MMM d, h a"
        return dateFormatter.string(from: date)
    }

    static func shortTime(selectedPlaceTime: String?) -> String {
        guard let selectedPlaceTime else { return "now" }
        return timeLabel(fromDateTime: selectedPlaceTime)
    }

    static func hourLabel(fromDateTime value: String, isNow: Bool = false) -> String {
        if isNow { return "Now" }
        return formatted(value, inputFormat: "yyyy-MM-dd'T'HH:mm", outputFormat: "ha").lowercased()
    }

    static func timeLabel(fromDateTime value: String) -> String {
        formatted(value, inputFormat: "yyyy-MM-dd'T'HH:mm", outputFormat: "h:mm a")
    }

    static func compactTimeLabel(fromDateTime value: String) -> String {
        formatted(value, inputFormat: "yyyy-MM-dd'T'HH:mm", outputFormat: "h:mm")
    }

    static func weekdayLabel(fromDate value: String, index: Int) -> String {
        if index == 0 { return "Today" }
        return formatted(value, inputFormat: "yyyy-MM-dd", outputFormat: "EEE")
    }

    static func fullWeekdayLabel(fromDate value: String) -> String {
        formatted(value, inputFormat: "yyyy-MM-dd", outputFormat: "EEEE")
    }

    static func mediumDateLabel(fromDate value: String) -> String {
        formatted(value, inputFormat: "yyyy-MM-dd", outputFormat: "MMM d")
    }

    static func radarFrameLabel(_ frame: RadarFrame) -> String {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter.string(from: frame.date)
    }

    private static func formatted(_ value: String, inputFormat: String, outputFormat: String) -> String {
        guard let date = date(value, inputFormat: inputFormat) else {
            return value
        }

        let output = DateFormatter()
        output.locale = .current
        output.dateFormat = outputFormat
        return output.string(from: date)
    }

    private static func dateTime(from value: String) -> Date? {
        date(value, inputFormat: "yyyy-MM-dd'T'HH:mm")
    }

    private static func date(_ value: String, inputFormat: String) -> Date? {
        let input = DateFormatter()
        input.locale = Locale(identifier: "en_US_POSIX")
        input.dateFormat = inputFormat
        return input.date(from: value)
    }
}
