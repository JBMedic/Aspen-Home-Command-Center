import CoreLocation
import Foundation

enum LocationServiceError: LocalizedError {
    case unavailable
    case denied
    case busy

    var errorDescription: String? {
        switch self {
        case .unavailable:
            "Location services are not available on this Mac."
        case .denied:
            "Location permission was not granted."
        case .busy:
            "A location request is already running."
        }
    }
}

final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var continuation: CheckedContinuation<CLLocation, Error>?
    private var waitingForAuthorization = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyThreeKilometers
    }

    func requestLocation() async throws -> CLLocation {
        guard CLLocationManager.locationServicesEnabled() else {
            throw LocationServiceError.unavailable
        }

        return try await withCheckedThrowingContinuation { continuation in
            guard self.continuation == nil else {
                continuation.resume(throwing: LocationServiceError.busy)
                return
            }

            self.continuation = continuation
            switch manager.authorizationStatus {
            case .notDetermined:
                waitingForAuthorization = true
                manager.requestWhenInUseAuthorization()
            case .authorizedAlways, .authorizedWhenInUse:
                manager.requestLocation()
            case .denied, .restricted:
                resume(throwing: LocationServiceError.denied)
            @unknown default:
                resume(throwing: LocationServiceError.unavailable)
            }
        }
    }

    func currentPlace() async throws -> WeatherPlace {
        let location = try await requestLocation()
        let coordinate = location.coordinate

        if let nativePlace = try? await nativeCurrentPlace(from: location),
           nativePlace.hasUsefulCurrentLocationName {
            return nativePlace
        }

        if let networkPlace = try? await networkCurrentPlace(
            latitude: coordinate.latitude,
            longitude: coordinate.longitude
        ) {
            return networkPlace
        }

        return WeatherPlace.current(
            latitude: coordinate.latitude,
            longitude: coordinate.longitude
        )
    }

    func namedCoordinatePlace(latitude: Double, longitude: Double) async -> WeatherPlace {
        if let networkPlace = try? await networkCurrentPlace(latitude: latitude, longitude: longitude) {
            return networkPlace
        }

        return WeatherPlace.current(latitude: latitude, longitude: longitude)
    }

    private func nativeCurrentPlace(from location: CLLocation) async throws -> WeatherPlace {
        let coordinate = location.coordinate
        let placemark = try await reverseGeocode(location)

        return WeatherPlace.current(
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            city: placemark.cityName,
            county: placemark.subAdministrativeArea,
            state: placemark.fullStateName,
            country: placemark.country
        )
    }

    private func networkCurrentPlace(latitude: Double, longitude: Double) async throws -> WeatherPlace {
        var components = URLComponents(string: "https://nominatim.openstreetmap.org/reverse")
        components?.queryItems = [
            URLQueryItem(name: "format", value: "jsonv2"),
            URLQueryItem(name: "lat", value: String(latitude)),
            URLQueryItem(name: "lon", value: String(longitude)),
            URLQueryItem(name: "zoom", value: "16"),
            URLQueryItem(name: "addressdetails", value: "1")
        ]

        guard let url = components?.url else {
            throw WeatherClientError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue("WeatherStudioNative/0.1 (local macOS app)", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw WeatherClientError.service("Reverse geocode response was not HTTP.")
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            throw WeatherClientError.badStatus(httpResponse.statusCode)
        }

        let reverse = try JSONDecoder().decode(ReverseGeocodeResponse.self, from: data)
        guard let address = reverse.address else {
            throw LocationServiceError.unavailable
        }

        return WeatherPlace.current(
            latitude: latitude,
            longitude: longitude,
            city: address.bestCityName,
            county: address.county,
            state: address.state,
            country: address.country
        )
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard waitingForAuthorization else { return }
        waitingForAuthorization = false

        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            manager.requestLocation()
        case .denied, .restricted:
            resume(throwing: LocationServiceError.denied)
        case .notDetermined:
            waitingForAuthorization = true
        @unknown default:
            resume(throwing: LocationServiceError.unavailable)
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            resume(throwing: LocationServiceError.unavailable)
            return
        }

        resume(returning: location)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        resume(throwing: error)
    }

    private func resume(returning location: CLLocation) {
        continuation?.resume(returning: location)
        continuation = nil
    }

    private func resume(throwing error: Error) {
        continuation?.resume(throwing: error)
        continuation = nil
    }

    private func reverseGeocode(_ location: CLLocation) async throws -> CLPlacemark {
        try await withCheckedThrowingContinuation { continuation in
            geocoder.reverseGeocodeLocation(location, preferredLocale: .current) { placemarks, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let placemark = placemarks?.first else {
                    continuation.resume(throwing: LocationServiceError.unavailable)
                    return
                }

                continuation.resume(returning: placemark)
            }
        }
    }
}

private extension WeatherPlace {
    var hasUsefulCurrentLocationName: Bool {
        guard id.hasPrefix("current-") else { return true }
        return name != "Current Location" && country != nil && (county != nil || admin1 != nil)
    }
}

private extension CLPlacemark {
    var cityName: String? {
        [locality, subLocality, name]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    var fullStateName: String? {
        guard let administrativeArea, !administrativeArea.isEmpty else {
            return nil
        }

        if isoCountryCode == "US",
           let fullName = USStateNames.namesByAbbreviation[administrativeArea] {
            return fullName
        }

        return administrativeArea
    }
}

private enum USStateNames {
    static let namesByAbbreviation = [
        "AL": "Alabama",
        "AK": "Alaska",
        "AZ": "Arizona",
        "AR": "Arkansas",
        "CA": "California",
        "CO": "Colorado",
        "CT": "Connecticut",
        "DE": "Delaware",
        "FL": "Florida",
        "GA": "Georgia",
        "HI": "Hawaii",
        "ID": "Idaho",
        "IL": "Illinois",
        "IN": "Indiana",
        "IA": "Iowa",
        "KS": "Kansas",
        "KY": "Kentucky",
        "LA": "Louisiana",
        "ME": "Maine",
        "MD": "Maryland",
        "MA": "Massachusetts",
        "MI": "Michigan",
        "MN": "Minnesota",
        "MS": "Mississippi",
        "MO": "Missouri",
        "MT": "Montana",
        "NE": "Nebraska",
        "NV": "Nevada",
        "NH": "New Hampshire",
        "NJ": "New Jersey",
        "NM": "New Mexico",
        "NY": "New York",
        "NC": "North Carolina",
        "ND": "North Dakota",
        "OH": "Ohio",
        "OK": "Oklahoma",
        "OR": "Oregon",
        "PA": "Pennsylvania",
        "RI": "Rhode Island",
        "SC": "South Carolina",
        "SD": "South Dakota",
        "TN": "Tennessee",
        "TX": "Texas",
        "UT": "Utah",
        "VT": "Vermont",
        "VA": "Virginia",
        "WA": "Washington",
        "WV": "West Virginia",
        "WI": "Wisconsin",
        "WY": "Wyoming",
        "DC": "District of Columbia"
    ]
}
