import Foundation

struct ReverseGeocodeResponse: Decodable {
    var address: ReverseGeocodeAddress?
}

struct ReverseGeocodeAddress: Decodable {
    var city: String?
    var town: String?
    var village: String?
    var hamlet: String?
    var municipality: String?
    var county: String?
    var state: String?
    var country: String?
    var postcode: String?

    var bestCityName: String? {
        [city, town, village, municipality, hamlet]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }
}
