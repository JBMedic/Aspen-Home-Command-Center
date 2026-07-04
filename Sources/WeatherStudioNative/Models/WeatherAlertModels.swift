import Foundation

struct WeatherAlertCollection: Decodable {
    var features: [WeatherAlertFeature]
}

struct WeatherAlertFeature: Decodable, Identifiable {
    var identifier: String?
    var properties: WeatherAlertProperties

    var id: String {
        identifier ?? properties.id ?? "\(properties.event)-\(properties.sent ?? properties.effective ?? properties.onset ?? properties.expires ?? "unknown")"
    }

    enum CodingKeys: String, CodingKey {
        case identifier = "id"
        case properties
    }
}

struct WeatherAlertProperties: Decodable {
    var id: String?
    var event: String
    var severity: String?
    var certainty: String?
    var urgency: String?
    var headline: String?
    var description: String?
    var instruction: String?
    var sent: String?
    var effective: String?
    var onset: String?
    var expires: String?
    var ends: String?
    var status: String?
    var messageType: String?

    enum CodingKeys: String, CodingKey {
        case id
        case event
        case severity
        case certainty
        case urgency
        case headline
        case description
        case instruction
        case sent
        case effective
        case onset
        case expires
        case ends
        case status
        case messageType
    }
}

extension WeatherAlertProperties {
    var isTornadoRelevant: Bool {
        event.localizedCaseInsensitiveContains("tornado")
    }

    var isSevereRelevant: Bool {
        isTornadoRelevant ||
        event.localizedCaseInsensitiveContains("severe thunderstorm") ||
        event.localizedCaseInsensitiveContains("extreme wind") ||
        event.localizedCaseInsensitiveContains("flash flood") ||
        severity == "Extreme" ||
        severity == "Severe"
    }

    var issuedTimeLabel: String {
        WeatherFormatters.alertTimeLabel(fromISO8601: sent ?? effective ?? onset)
    }

    var expiresTimeLabel: String {
        WeatherFormatters.alertTimeLabel(fromISO8601: ends ?? expires)
    }

    var shouldPopEmergencyWarning: Bool {
        let lowercasedEvent = event.lowercased()
        return lowercasedEvent.contains("emergency") ||
        lowercasedEvent.contains("warning") ||
        severity == "Extreme"
    }

    var emergencyPriority: Int {
        let lowercasedEvent = event.lowercased()

        if lowercasedEvent.contains("tornado emergency") { return 0 }
        if lowercasedEvent.contains("tornado warning") { return 1 }
        if lowercasedEvent.contains("flash flood emergency") { return 2 }
        if lowercasedEvent.contains("severe thunderstorm warning") { return 3 }
        if severity == "Extreme" { return 4 }
        if lowercasedEvent.contains("warning") { return 5 }
        return 9
    }
}

struct EmergencyWeatherWarning: Identifiable, Equatable {
    var id: String
    var placeName: String
    var event: String
    var headline: String
    var severity: String
    var urgency: String
    var certainty: String
    var issued: String
    var expires: String
    var description: String
    var instruction: String
    var symbolName: String
    var priority: Int

    init(alert: WeatherAlertFeature, placeName: String) {
        let properties = alert.properties
        id = alert.id
        self.placeName = placeName
        event = properties.event
        headline = properties.headline?.trimmedNonEmpty ?? properties.event
        severity = properties.severity?.trimmedNonEmpty ?? "Unknown"
        urgency = properties.urgency?.trimmedNonEmpty ?? "Unknown"
        certainty = properties.certainty?.trimmedNonEmpty ?? "Unknown"
        issued = properties.issuedTimeLabel
        expires = properties.expiresTimeLabel
        description = properties.description?.trimmedAlertBody ?? "No additional alert description was provided."
        instruction = properties.instruction?.trimmedAlertBody ?? "Follow local emergency guidance and official instructions."
        symbolName = properties.isTornadoRelevant ? "tornado" : "exclamationmark.triangle.fill"
        priority = properties.emergencyPriority
    }
}

extension Array where Element == WeatherAlertFeature {
    func highestPriorityEmergencyWarning(for placeName: String) -> EmergencyWeatherWarning? {
        compactMap { alert in
            alert.properties.shouldPopEmergencyWarning ? EmergencyWeatherWarning(alert: alert, placeName: placeName) : nil
        }
        .sorted {
            if $0.priority == $1.priority {
                return $0.event < $1.event
            }
            return $0.priority < $1.priority
        }
        .first
    }
}

private extension String {
    var trimmedNonEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    var trimmedAlertBody: String {
        let normalized = replacingOccurrences(of: "\n\n", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard normalized.count > 520 else {
            return normalized
        }

        let index = normalized.index(normalized.startIndex, offsetBy: 520)
        return "\(normalized[..<index])..."
    }
}
