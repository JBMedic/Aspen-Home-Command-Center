import Foundation

struct AspenCommandLaunchResult: Equatable {
    enum Status: Equatable {
        case idle
        case launched
        case appMissing
        case failed
    }

    var status: Status
    var title: String
    var detail: String
    var appPath: String?
    var handoffPath: String?
    var checkedAt: Date

    static let idle = AspenCommandLaunchResult(
        status: .idle,
        title: "Aspen Command ready",
        detail: "Launch Aspen Security from Weather Studio.",
        appPath: nil,
        handoffPath: nil,
        checkedAt: Date()
    )
}

struct AspenCommandSecurityHandoff: Codable {
    struct WeatherContext: Codable {
        var placeName: String
        var placeSubtitle: String
        var condition: String
        var feelsLike: String
        var severeAlertCount: Int
        var aspenSecurityAPI: String
    }

    var id: String
    var sourceApp: String
    var targetApp: String
    var route: String
    var workspace: String
    var action: String
    var targetProvider: String?
    var createdAt: String
    var weatherContext: WeatherContext
}
