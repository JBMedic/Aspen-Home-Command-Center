import Foundation

struct RadarCatalog: Equatable {
    var host: String
    var frames: [RadarFrame]

    var latestFrame: RadarFrame? { frames.last }
}

struct RadarFrame: Decodable, Identifiable, Equatable {
    var time: Int
    var path: String

    var id: String { path }

    var date: Date {
        Date(timeIntervalSince1970: TimeInterval(time))
    }
}

struct RainViewerResponse: Decodable {
    var host: String
    var radar: RainViewerRadar
}

struct RainViewerRadar: Decodable {
    var past: [RadarFrame]
}
