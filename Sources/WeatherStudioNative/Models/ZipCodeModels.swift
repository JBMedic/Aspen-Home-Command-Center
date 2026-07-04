import Foundation

struct ZipCodeLookupResponse: Decodable {
    var postCode: String
    var country: String
    var countryAbbreviation: String
    var places: [ZipCodeLookupPlace]

    enum CodingKeys: String, CodingKey {
        case postCode = "post code"
        case country
        case countryAbbreviation = "country abbreviation"
        case places
    }
}

struct ZipCodeLookupPlace: Decodable {
    var placeName: String
    var longitude: String
    var latitude: String
    var state: String
    var stateAbbreviation: String

    enum CodingKeys: String, CodingKey {
        case placeName = "place name"
        case longitude
        case latitude
        case state
        case stateAbbreviation = "state abbreviation"
    }
}

extension ZipCodeLookupResponse {
    var weatherPlaces: [WeatherPlace] {
        places.enumerated().compactMap { index, place in
            guard let latitude = Double(place.latitude),
                  let longitude = Double(place.longitude) else {
                return nil
            }

            return WeatherPlace(
                id: "zip-us-\(postCode)-\(index)",
                name: place.placeName,
                admin1: place.state,
                country: country,
                latitude: latitude,
                longitude: longitude,
                timezone: "auto",
                postalCode: postCode
            )
        }
    }
}
