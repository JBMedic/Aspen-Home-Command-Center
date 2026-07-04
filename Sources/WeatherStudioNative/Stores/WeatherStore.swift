import CoreLocation
import Foundation

@MainActor
final class WeatherStore: ObservableObject {
    @Published var selectedPlace: WeatherPlace
    @Published var forecast: ForecastResponse?
    @Published var savedPlaces: [WeatherPlace]
    @Published var searchText = ""
    @Published var searchResults: [WeatherPlace] = []
    @Published var zipCodePreviewText = ""
    @Published var isResolvingZipCode = false
    @Published var statusText = ""
    @Published var lastError: String?
    @Published var isLoading = false
    @Published var unit: TemperatureUnit
    @Published var worldSnapshots: [WorldWeatherSnapshot] = []
    @Published var climateSummary: ClimateSummary?
    @Published var radarCatalog: RadarCatalog?
    @Published var selectedRadarFrame: RadarFrame?
    @Published var weatherAlerts: [WeatherAlertFeature] = []
    @Published var emergencyWarning: EmergencyWeatherWarning?
    @Published var aspenSecuritySnapshot: AspenSecuritySnapshot
    @Published var aspenRingSnapshot: AspenRingIntegrationSnapshot
    @Published var homeAutomationSnapshot: AspenHomeAutomationSnapshot
    @Published var aspenNetworkSyncSnapshot: WeatherStudioNetworkSyncSnapshot
    @Published var aspenCommandLaunchResult: AspenCommandLaunchResult
    @Published var weatherAlarms: [WeatherAlarm]
    @Published var ringingAlarm: WeatherAlarm?
    @Published var isLoadingWorld = false
    @Published var isLoadingClimate = false
    @Published var isLoadingRadar = false
    @Published var isLoadingAlerts = false
    @Published var isLoadingAspenSecurity = false
    @Published var isLoadingHomeAutomation = false
    @Published var isLoadingAspenNetworkSync = false
    @Published var isOpeningAspenSecurityApp = false
    @Published var climateStatusText = "Climate projection not loaded yet"
    @Published var radarStatusText = "Radar not loaded yet"
    @Published var alertStatusText = "Severe alert feed not loaded yet"
    @Published var aspenSecurityStatusText = "Aspen Security not checked yet"
    @Published var aspenRingStatusText = "Ring integration not checked yet"
    @Published var homeAutomationStatusText = "Home automation not checked yet"
    @Published var aspenNetworkSyncStatusText = "Network sync not checked yet"
    @Published var appTheme: AppDisplayTheme
    @Published var profileName: String {
        didSet { UserDefaults.standard.set(profileName, forKey: Keys.profileName) }
    }
    @Published var rainAlertsEnabled: Bool {
        didSet { UserDefaults.standard.set(rainAlertsEnabled, forKey: Keys.rainAlertsEnabled) }
    }
    @Published var stormAlertsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(stormAlertsEnabled, forKey: Keys.stormAlertsEnabled)
            if !stormAlertsEnabled {
                emergencyWarning = nil
            }
        }
    }
    @Published var radarAutoRefreshEnabled: Bool {
        didSet { UserDefaults.standard.set(radarAutoRefreshEnabled, forKey: Keys.radarAutoRefreshEnabled) }
    }
    @Published var stabilityModeEnabled: Bool {
        didSet {
            UserDefaults.standard.set(stabilityModeEnabled, forKey: Keys.stabilityModeEnabled)
            if stabilityModeEnabled {
                radarAutoRefreshEnabled = false
            }
        }
    }

    private enum Keys {
        static let savedPlaces = "WeatherStudioNative.savedPlaces"
        static let unit = "WeatherStudioNative.unit"
        static let appTheme = "WeatherStudioNative.appTheme"
        static let profileName = "WeatherStudioNative.profileName"
        static let rainAlertsEnabled = "WeatherStudioNative.rainAlertsEnabled"
        static let stormAlertsEnabled = "WeatherStudioNative.stormAlertsEnabled"
        static let radarAutoRefreshEnabled = "WeatherStudioNative.radarAutoRefreshEnabled"
        static let stabilityModeEnabled = "WeatherStudioNative.stabilityModeEnabled"
        static let acknowledgedEmergencyWarningIDs = "WeatherStudioNative.acknowledgedEmergencyWarningIDs"
        static let weatherAlarms = "WeatherStudioNative.weatherAlarms"
    }

    private let client = OpenMeteoClient()
    private let radarClient = RainViewerClient()
    private let alertClient = WeatherAlertClient()
    private let zipLookupClient = ZipCodeLookupClient()
    private let aspenSecurityClient = AspenSecurityClient()
    private let homeAutomationClient = AspenHomeAutomationClient()
    private let aspenNetworkSyncClient = WeatherStudioNetworkSyncClient()
    private let aspenCommandLauncher = AspenCommandLauncher()
    private let locationService = LocationService()
    private var hasBootstrapped = false
    private var isMonitoringAlarms = false
    private var firedAlarmMinuteKeys: Set<String> = []

    init() {
        let decodedPlaces = Self.loadSavedPlaces()
        savedPlaces = decodedPlaces
        weatherAlarms = Self.loadWeatherAlarms()
        aspenSecuritySnapshot = .notChecked()
        aspenRingSnapshot = .notChecked()
        homeAutomationSnapshot = .notChecked()
        aspenNetworkSyncSnapshot = .empty
        aspenCommandLaunchResult = .idle
        selectedPlace = decodedPlaces.first ?? .chicago
        unit = TemperatureUnit(rawValue: UserDefaults.standard.string(forKey: Keys.unit) ?? "") ?? .fahrenheit
        appTheme = AppDisplayTheme(rawValue: UserDefaults.standard.string(forKey: Keys.appTheme) ?? "") ?? .regular
        profileName = UserDefaults.standard.string(forKey: Keys.profileName) ?? NSUserName()
        rainAlertsEnabled = UserDefaults.standard.object(forKey: Keys.rainAlertsEnabled) as? Bool ?? true
        stormAlertsEnabled = UserDefaults.standard.object(forKey: Keys.stormAlertsEnabled) as? Bool ?? true
        let storedStabilityMode = UserDefaults.standard.object(forKey: Keys.stabilityModeEnabled) as? Bool ?? true
        stabilityModeEnabled = storedStabilityMode
        radarAutoRefreshEnabled = storedStabilityMode ? false : (UserDefaults.standard.object(forKey: Keys.radarAutoRefreshEnabled) as? Bool ?? false)
    }

    var displayedSavedPlaces: [WeatherPlace] {
        savedPlaces.isEmpty ? [.chicago] : savedPlaces
    }

    var isSelectedPlaceSaved: Bool {
        savedPlaces.contains { $0.id == selectedPlace.id }
    }

    var comparisonPlaces: [WeatherPlace] {
        uniquePlaces([selectedPlace] + savedPlaces + WeatherPlace.worldCities)
    }

    func bootstrap() async {
        guard !hasBootstrapped else { return }
        hasBootstrapped = true
        await upgradeSavedCurrentLocationIfNeeded()
        await load(place: selectedPlace)
    }

    func load(place: WeatherPlace) async {
        selectedPlace = place
        await refresh()
    }

    func refresh() async {
        isLoading = true
        statusText = "Updating \(selectedPlace.displayName)..."
        defer { isLoading = false }

        do {
            forecast = try await client.fetchForecast(for: selectedPlace, unit: unit)
            lastError = nil
            statusText = "Updated \(WeatherFormatters.shortTime(selectedPlaceTime: forecast?.current.time))"
            if !stabilityModeEnabled {
                Task { await loadSupportingData() }
            }
        } catch {
            lastError = error.localizedDescription
            statusText = "Could not update \(selectedPlace.displayName)"
        }
    }

    func search() async {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            searchResults = []
            lastError = WeatherClientError.emptySearch.localizedDescription
            return
        }

        isLoading = true
        statusText = "Searching for \(query)..."
        defer { isLoading = false }

        do {
            if ZipCodeLookupClient.usZipCode(from: query) != nil {
                searchResults = try await zipLookupClient.lookupUSZip(query: query)
                zipCodePreviewText = zipPreviewText(for: searchResults.first)
            } else {
                searchResults = try await client.searchLocations(query: query)
                zipCodePreviewText = ""
            }
            lastError = nil
            if let first = searchResults.first, first.postalCode != nil {
                statusText = "ZIP \(first.postalCode ?? "") is \(first.displayName)"
            } else {
                statusText = searchResults.isEmpty ? "No places found" : "\(searchResults.count) places found"
            }
        } catch {
            searchResults = []
            lastError = error.localizedDescription
            statusText = "Search failed"
        }
    }

    func updateZipCodePreview() async {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard ZipCodeLookupClient.usZipCode(from: query) != nil else {
            zipCodePreviewText = ""
            return
        }

        isResolvingZipCode = true
        defer { isResolvingZipCode = false }

        do {
            let places = try await zipLookupClient.lookupUSZip(query: query)
            guard searchText.trimmingCharacters(in: .whitespacesAndNewlines) == query else { return }
            zipCodePreviewText = zipPreviewText(for: places.first)
        } catch {
            guard searchText.trimmingCharacters(in: .whitespacesAndNewlines) == query else { return }
            zipCodePreviewText = error.localizedDescription
        }
    }

    func clearSearch() {
        searchText = ""
        searchResults = []
        zipCodePreviewText = ""
    }

    func setUnit(_ newUnit: TemperatureUnit) {
        guard unit != newUnit else { return }
        unit = newUnit
        UserDefaults.standard.set(newUnit.rawValue, forKey: Keys.unit)
        Task { await refresh() }
    }

    func setAppTheme(_ newTheme: AppDisplayTheme) {
        guard appTheme != newTheme else { return }
        appTheme = newTheme
        UserDefaults.standard.set(newTheme.rawValue, forKey: Keys.appTheme)
    }

    func monitorAlarms() async {
        guard !isMonitoringAlarms else { return }
        isMonitoringAlarms = true
        defer { isMonitoringAlarms = false }

        while !Task.isCancelled {
            checkDueAlarms()

            do {
                try await Task.sleep(for: .seconds(20))
            } catch {
                return
            }
        }
    }

    func addAlarm(
        for place: WeatherPlace,
        title: String,
        date: Date,
        repeatsDaily: Bool
    ) {
        let timeZoneIdentifier = resolvedTimeZoneIdentifier(for: place)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZoneIdentifier) ?? .current
        let components = calendar.dateComponents([.hour, .minute], from: date)

        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let alarm = WeatherAlarm(
            title: trimmedTitle.isEmpty ? "Weather alarm" : trimmedTitle,
            place: place,
            timeZoneIdentifier: timeZoneIdentifier,
            hour: components.hour ?? 7,
            minute: components.minute ?? 0,
            repeatsDaily: repeatsDaily
        )

        weatherAlarms.insert(alarm, at: 0)
        persistWeatherAlarms()
    }

    func deleteAlarm(_ alarm: WeatherAlarm) {
        weatherAlarms.removeAll { $0.id == alarm.id }
        persistWeatherAlarms()
    }

    func toggleAlarm(_ alarm: WeatherAlarm) {
        guard let index = weatherAlarms.firstIndex(where: { $0.id == alarm.id }) else { return }
        weatherAlarms[index].isEnabled.toggle()
        persistWeatherAlarms()
    }

    func stopRingingAlarm() {
        ringingAlarm = nil
    }

    func snoozeRingingAlarm(minutes: Int = 10) {
        guard let alarm = ringingAlarm else { return }
        let snoozeDate = Date().addingTimeInterval(TimeInterval(minutes * 60))
        let snoozePlace = WeatherPlace(
            id: alarm.placeID,
            name: alarm.placeName,
            admin1: nil,
            country: nil,
            latitude: selectedPlace.latitude,
            longitude: selectedPlace.longitude,
            timezone: alarm.timeZoneIdentifier
        )
        addAlarm(
            for: snoozePlace,
            title: "\(alarm.title) snooze",
            date: snoozeDate,
            repeatsDaily: false
        )
        ringingAlarm = nil
    }

    func toggleSavedSelectedPlace() {
        if isSelectedPlaceSaved {
            savedPlaces.removeAll { $0.id == selectedPlace.id }
        } else {
            save(place: selectedPlace)
            Task { await loadWorldBoard() }
            return
        }

        persistSavedPlaces()
        Task { await loadWorldBoard() }
    }

    func save(place: WeatherPlace) {
        savedPlaces.removeAll { $0.id == place.id }
        savedPlaces.insert(place, at: 0)
        savedPlaces = Array(savedPlaces.prefix(12))
        persistSavedPlaces()
    }

    func useCurrentLocation(save shouldSave: Bool = false) async {
        isLoading = true
        statusText = "Checking current location..."
        defer { isLoading = false }

        do {
            let place = try await locationService.currentPlace()
            if shouldSave {
                save(place: place)
            }
            lastError = nil
            await load(place: place)
        } catch {
            lastError = error.localizedDescription
            statusText = "Location unavailable"
        }
    }

    func loadSupportingData() async {
        await loadRadarFramesIfNeeded()
        await loadAlertFeed()
        await loadWorldBoard()
        await loadClimateProjection()
        await refreshAspenSecurity()
        await refreshHomeAutomation()
        await refreshAspenNetworkSync()
    }

    func loadWorldBoard() async {
        let places = comparisonPlaces
        guard !places.isEmpty else {
            worldSnapshots = []
            return
        }

        isLoadingWorld = true
        defer { isLoadingWorld = false }

        do {
            let forecasts = try await client.fetchForecasts(for: places, unit: unit)
            worldSnapshots = places.compactMap { place in
                forecasts[place.id].map { WorldWeatherSnapshot(place: place, forecast: $0, unit: unit) }
            }
        } catch {
            worldSnapshots = []
        }
    }

    func loadRadarFramesIfNeeded(force: Bool = false) async {
        guard force || radarCatalog == nil else { return }
        isLoadingRadar = true
        radarStatusText = "Loading recent radar frames..."
        defer { isLoadingRadar = false }

        do {
            let catalog = try await radarClient.fetchRadarCatalog()
            radarCatalog = catalog
            selectedRadarFrame = catalog.latestFrame
            radarStatusText = catalog.latestFrame.map { "Radar frame \(WeatherFormatters.radarFrameLabel($0))" } ?? "No radar frames available"
        } catch {
            radarStatusText = "Radar unavailable"
        }
    }

    func selectRadarFrame(_ frame: RadarFrame) {
        selectedRadarFrame = frame
        radarStatusText = "Radar frame \(WeatherFormatters.radarFrameLabel(frame))"
    }

    func loadAlertFeed() async {
        isLoadingAlerts = true
        alertStatusText = "Checking severe alerts..."
        defer { isLoadingAlerts = false }

        do {
            weatherAlerts = try await alertClient.fetchAlerts(for: selectedPlace)
            let severeCount = weatherAlerts.filter(\.properties.isSevereRelevant).count
            let emergencyCount = weatherAlerts.filter(\.properties.shouldPopEmergencyWarning).count
            if severeCount > 0 {
                alertStatusText = "\(severeCount) severe alert\(severeCount == 1 ? "" : "s") · \(emergencyCount) warning\(emergencyCount == 1 ? "" : "s")"
            } else {
                alertStatusText = "No tornado or severe storm alerts in recent NWS feed"
            }
            presentEmergencyWarningIfNeeded()
        } catch let error as WeatherAlertClientError {
            weatherAlerts = []
            emergencyWarning = nil
            alertStatusText = error.localizedDescription
        } catch {
            weatherAlerts = []
            emergencyWarning = nil
            alertStatusText = "Severe alert feed unavailable"
        }
    }

    func acknowledgeEmergencyWarning() {
        guard let warningID = emergencyWarning?.id else {
            emergencyWarning = nil
            return
        }

        var acknowledgedIDs = acknowledgedEmergencyWarningIDs
        acknowledgedIDs.insert(warningID)
        UserDefaults.standard.set(Array(Array(acknowledgedIDs).suffix(80)), forKey: Keys.acknowledgedEmergencyWarningIDs)
        emergencyWarning = nil
    }

    func refreshAspenSecurity() async {
        isLoadingAspenSecurity = true
        aspenSecurityStatusText = "Checking Aspen Security Live Core..."
        aspenRingStatusText = "Checking Ring integration..."
        defer { isLoadingAspenSecurity = false }

        do {
            let snapshot = try await aspenSecurityClient.fetchHealth()
            aspenSecuritySnapshot = snapshot
            let scoreText = snapshot.score.map { " · score \($0)" } ?? ""
            aspenSecurityStatusText = "Aspen Security \(snapshot.status)\(scoreText)"
        } catch {
            let message = error.localizedDescription
            aspenSecuritySnapshot = .offline(message: message, apiURL: aspenSecurityClient.apiURL)
            aspenSecurityStatusText = "Aspen Security offline"
        }

        let ringSnapshot = await aspenSecurityClient.fetchRingIntegration()
        aspenRingSnapshot = ringSnapshot
        aspenRingStatusText = "Ring \(ringSnapshot.readinessLabel.lowercased()) · \(ringSnapshot.source.label)"
    }

    func refreshHomeAutomation() async {
        isLoadingHomeAutomation = true
        homeAutomationStatusText = "Checking Aspen Home bridge..."
        defer { isLoadingHomeAutomation = false }

        let snapshot = await homeAutomationClient.fetchSnapshot()
        homeAutomationSnapshot = snapshot

        if snapshot.source == .unavailable {
            homeAutomationStatusText = "Home automation bridge missing"
        } else {
            homeAutomationStatusText = "Home \(snapshot.readinessLabel.lowercased()) · \(snapshot.connectedProviders.count)/\(snapshot.providers.count) providers"
        }
    }

    func refreshAspenNetworkSync() async {
        isLoadingAspenNetworkSync = true
        aspenNetworkSyncStatusText = "Checking Aspen Command Network sync..."
        defer { isLoadingAspenNetworkSync = false }

        let snapshot = await aspenNetworkSyncClient.fetchSnapshot()
        aspenNetworkSyncSnapshot = snapshot

        if snapshot.hasEvidence {
            if snapshot.context.lowercased().contains("fallback") {
                aspenNetworkSyncStatusText = "Network partial bridge · Evidence \(snapshot.securityScore)/100"
            } else {
                aspenNetworkSyncStatusText = "Network \(snapshot.securityPosture.lowercased()) · Security \(snapshot.securityScore)/100"
            }
        } else {
            aspenNetworkSyncStatusText = "Network sync not published by Aspen Command yet"
        }
    }

    func openAspenNetworkSyncContract() {
        aspenNetworkSyncClient.openContractFile()
    }

    func openAspenSecurityApp() async {
        isOpeningAspenSecurityApp = true
        defer { isOpeningAspenSecurityApp = false }

        let severeAlertCount = weatherAlerts.filter(\.properties.isSevereRelevant).count
        aspenCommandLaunchResult = await aspenCommandLauncher.openSecurityWorkspace(
            place: selectedPlace,
            forecast: forecast,
            unit: unit,
            securitySnapshot: aspenSecuritySnapshot,
            severeAlertCount: severeAlertCount
        )
    }

    func loadClimateProjection() async {
        isLoadingClimate = true
        climateStatusText = "Loading 2035 climate projection..."
        defer { isLoadingClimate = false }

        do {
            climateSummary = try await client.fetchClimateSummary(for: selectedPlace, unit: unit)
            climateStatusText = "2035 model projection loaded"
        } catch {
            climateStatusText = "Climate projection unavailable"
        }
    }

    private func persistSavedPlaces() {
        do {
            let data = try JSONEncoder().encode(savedPlaces)
            UserDefaults.standard.set(data, forKey: Keys.savedPlaces)
        } catch {
            lastError = "Could not save places."
        }
    }

    private static func loadSavedPlaces() -> [WeatherPlace] {
        guard let data = UserDefaults.standard.data(forKey: Keys.savedPlaces) else {
            return []
        }

        return (try? JSONDecoder().decode([WeatherPlace].self, from: data)) ?? []
    }

    private func persistWeatherAlarms() {
        do {
            let data = try JSONEncoder().encode(weatherAlarms)
            UserDefaults.standard.set(data, forKey: Keys.weatherAlarms)
        } catch {
            lastError = "Could not save alarms."
        }
    }

    private static func loadWeatherAlarms() -> [WeatherAlarm] {
        guard let data = UserDefaults.standard.data(forKey: Keys.weatherAlarms) else {
            return []
        }

        return (try? JSONDecoder().decode([WeatherAlarm].self, from: data)) ?? []
    }

    private func uniquePlaces(_ places: [WeatherPlace]) -> [WeatherPlace] {
        var seen: Set<String> = []
        var unique: [WeatherPlace] = []

        for place in places where !seen.contains(place.id) {
            seen.insert(place.id)
            unique.append(place)
        }

        return unique
    }

    private func upgradeSavedCurrentLocationIfNeeded() async {
        var didUpgrade = false

        for index in savedPlaces.indices where savedPlaces[index].needsCurrentLocationMetadata {
            let upgradedPlace = await locationService.namedCoordinatePlace(
                latitude: savedPlaces[index].latitude,
                longitude: savedPlaces[index].longitude
            )
            savedPlaces[index] = upgradedPlace
            didUpgrade = true

            if selectedPlace.id == upgradedPlace.id || selectedPlace.needsCurrentLocationMetadata {
                selectedPlace = upgradedPlace
            }
        }

        if selectedPlace.needsCurrentLocationMetadata {
            selectedPlace = await locationService.namedCoordinatePlace(
                latitude: selectedPlace.latitude,
                longitude: selectedPlace.longitude
            )
            didUpgrade = true
        }

        if didUpgrade {
            persistSavedPlaces()
        }
    }

    private var acknowledgedEmergencyWarningIDs: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: Keys.acknowledgedEmergencyWarningIDs) ?? [])
    }

    private func checkDueAlarms(now: Date = Date()) {
        guard ringingAlarm == nil else { return }

        for alarm in weatherAlarms where alarm.shouldFire(at: now) {
            let fireKey = alarm.fireKey(for: now)
            guard !firedAlarmMinuteKeys.contains(fireKey) else { continue }

            firedAlarmMinuteKeys.insert(fireKey)
            ringingAlarm = alarm

            if !alarm.repeatsDaily, let index = weatherAlarms.firstIndex(where: { $0.id == alarm.id }) {
                weatherAlarms[index].isEnabled = false
                persistWeatherAlarms()
            }

            return
        }
    }

    func resolvedTimeZoneIdentifier(for place: WeatherPlace) -> String {
        if let timezone = place.timezone,
           timezone != "auto",
           TimeZone(identifier: timezone) != nil {
            return timezone
        }

        return TimeZone.current.identifier
    }

    private func presentEmergencyWarningIfNeeded() {
        guard stormAlertsEnabled,
              let warning = weatherAlerts.highestPriorityEmergencyWarning(for: selectedPlace.displayName),
              !acknowledgedEmergencyWarningIDs.contains(warning.id) else {
            return
        }

        emergencyWarning = warning
    }

    private func zipPreviewText(for place: WeatherPlace?) -> String {
        guard let place, let postalCode = place.postalCode else {
            return ""
        }

        let locality = [place.admin1, place.country]
            .compactMap { $0 }
            .joined(separator: ", ")

        return locality.isEmpty
            ? "ZIP \(postalCode): \(place.displayName)"
            : "ZIP \(postalCode): \(place.displayName), \(locality)"
    }
}
