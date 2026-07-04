import Foundation

struct WeatherAlarm: Codable, Identifiable, Equatable {
    var id: String
    var title: String
    var placeID: String
    var placeName: String
    var regionName: String
    var timeZoneIdentifier: String
    var hour: Int
    var minute: Int
    var isEnabled: Bool
    var repeatsDaily: Bool

    init(
        id: String = UUID().uuidString,
        title: String,
        place: WeatherPlace,
        timeZoneIdentifier: String,
        hour: Int,
        minute: Int,
        isEnabled: Bool = true,
        repeatsDaily: Bool = true
    ) {
        self.id = id
        self.title = title
        placeID = place.id
        placeName = place.displayName
        regionName = place.subtitle
        self.timeZoneIdentifier = timeZoneIdentifier
        self.hour = hour
        self.minute = minute
        self.isEnabled = isEnabled
        self.repeatsDaily = repeatsDaily
    }

    var timeZone: TimeZone {
        TimeZone(identifier: timeZoneIdentifier) ?? .current
    }

    func fireKey(for date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)

        let year = components.year.map(String.init) ?? "year"
        let month = components.month.map(String.init) ?? "month"
        let day = components.day.map(String.init) ?? "day"
        let hour = components.hour.map(String.init) ?? "hour"
        let minute = components.minute.map(String.init) ?? "minute"

        return [id, year, month, day, hour, minute].joined(separator: "-")
    }

    func shouldFire(at date: Date) -> Bool {
        guard isEnabled else { return false }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let components = calendar.dateComponents([.hour, .minute], from: date)
        return components.hour == hour && components.minute == minute
    }

    func nextFireDate(after date: Date = Date()) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let startOfDay = calendar.startOfDay(for: date)
        guard var candidate = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: startOfDay) else {
            return nil
        }

        if candidate <= date {
            candidate = calendar.date(byAdding: .day, value: 1, to: candidate) ?? candidate
        }

        return candidate
    }
}
