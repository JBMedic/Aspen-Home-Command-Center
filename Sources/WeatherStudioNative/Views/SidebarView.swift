import SwiftUI

struct SidebarView: View {
    var body: some View {
        WeatherPlacesSidebarView()
    }
}

struct WeatherPlacesSidebarView: View {
    @EnvironmentObject private var store: WeatherStore
    @AppStorage("WeatherStudioNative.placeGroupingMode") private var groupingModeRaw = PlaceGroupingMode.region.rawValue
    @State private var isAddingArea = false

    private var groupingMode: PlaceGroupingMode {
        PlaceGroupingMode(rawValue: groupingModeRaw) ?? .region
    }

    var body: some View {
        List {
            Section {
                Picker("Break Up By", selection: Binding(
                    get: { groupingMode },
                    set: { groupingModeRaw = $0.rawValue }
                )) {
                    ForEach(PlaceGroupingMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            } header: {
                SavedPlacesHeader(isAddingArea: $isAddingArea)
            }

            if isAddingArea {
                Section("Add Area") {
                    AddAreaPanel()
                }
            }

            ForEach(groupedPlaces(store.displayedSavedPlaces)) { group in
                Section(group.title) {
                    ForEach(group.places) { place in
                        PlaceButton(place: place)
                    }
                }
            }

            if isAddingArea {
                ForEach(groupedPlaces(suggestedPlaces)) { group in
                    Section("Suggested \(group.title)") {
                        ForEach(group.places) { place in
                            PlaceButton(place: place, showsSaveAction: true)
                        }
                    }
                }
            }

            if !store.searchResults.isEmpty {
                Section("Search Results") {
                    ForEach(store.searchResults) { place in
                        PlaceButton(place: place, showsSaveAction: true)
                    }

                    Button {
                        store.clearSearch()
                    } label: {
                        Label("Clear Results", systemImage: "xmark.circle")
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .bottom) {
            SidebarStatusView()
        }
    }

    private var suggestedPlaces: [WeatherPlace] {
        let displayedIDs = Set(store.displayedSavedPlaces.map(\.id))
        return WeatherPlace.worldCities.filter { !displayedIDs.contains($0.id) }
    }

    private func groupedPlaces(_ places: [WeatherPlace]) -> [PlaceGroup] {
        var orderedTitles: [String] = []
        var grouped: [String: [WeatherPlace]] = [:]

        for place in places {
            let title = groupingMode.groupTitle(for: place)
            if grouped[title] == nil {
                orderedTitles.append(title)
                grouped[title] = []
            }

            grouped[title]?.append(place)
        }

        return orderedTitles
            .sorted()
            .compactMap { title in
                guard let places = grouped[title], !places.isEmpty else { return nil }
                return PlaceGroup(title: title, places: places)
            }
    }
}

private struct PlaceButton: View {
    @EnvironmentObject private var store: WeatherStore
    var place: WeatherPlace
    var showsSaveAction = false

    private var isSavedOrDisplayed: Bool {
        store.displayedSavedPlaces.contains { $0.id == place.id }
    }

    var body: some View {
        HStack(spacing: 8) {
            Button {
                Task { await store.load(place: place) }
            } label: {
                PlaceRow(place: place, isSelected: store.selectedPlace.id == place.id)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            if showsSaveAction {
                Button {
                    saveAndOpen()
                } label: {
                    Image(systemName: isSavedOrDisplayed ? "checkmark.circle.fill" : "plus.circle.fill")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(isSavedOrDisplayed ? Color.accentColor : .secondary)
                .help(isSavedOrDisplayed ? "Already saved" : "Save area")
                .disabled(isSavedOrDisplayed)
            }
        }
        .listRowBackground(store.selectedPlace.id == place.id ? Color.accentColor.opacity(0.14) : Color.clear)
    }

    private func saveAndOpen() {
        store.save(place: place)
        Task { await store.load(place: place) }
    }
}

private struct PlaceRow: View {
    var place: WeatherPlace
    var isSelected: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: isSelected ? "mappin.circle.fill" : "mappin.circle")
                .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                .font(.title3)

            VStack(alignment: .leading, spacing: 2) {
                Text(place.displayName)
                    .font(.body.weight(.semibold))
                    .lineLimit(1)

                Text(place.subtitle)
                    .foregroundStyle(.secondary)
                    .font(.caption)
                    .lineLimit(1)

                if place.shouldShowCoordinateDetail {
                    Text(place.coordinateLabel)
                        .foregroundStyle(.secondary)
                        .font(.caption2.monospacedDigit())
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, 5)
        .contentShape(Rectangle())
    }
}

private struct SavedPlacesHeader: View {
    @Binding var isAddingArea: Bool

    var body: some View {
        HStack {
            Text("Saved Places")

            Spacer()

            Button {
                isAddingArea.toggle()
            } label: {
                Image(systemName: isAddingArea ? "minus.circle.fill" : "plus.circle.fill")
            }
            .buttonStyle(.borderless)
            .help(isAddingArea ? "Hide add area" : "Add another area")
        }
    }
}

private struct AddAreaPanel: View {
    @EnvironmentObject private var store: WeatherStore

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            TextField("City, ZIP, region", text: $store.searchText)
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    Task { await store.search() }
                }
                .onChange(of: store.searchText) { _ in
                    Task { await store.updateZipCodePreview() }
                }

            if store.isResolvingZipCode {
                HStack(spacing: 6) {
                    ProgressView()
                        .controlSize(.small)

                    Text("Finding city for ZIP...")
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            } else if !store.zipCodePreviewText.isEmpty {
                Label(store.zipCodePreviewText, systemImage: "mappin.and.ellipse")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            HStack(spacing: 8) {
                Button {
                    Task { await store.search() }
                } label: {
                    Label("Search", systemImage: "magnifyingglass")
                }
                .disabled(store.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Button {
                    Task { await store.useCurrentLocation(save: true) }
                } label: {
                    Label("Current", systemImage: "location.fill")
                }
            }
            .labelStyle(.iconOnly)

            Text("Search, then use the plus on a result. Suggested areas below follow the selected Region or Time Zone grouping.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 6)
    }
}

private struct SidebarStatusView: View {
    @EnvironmentObject private var store: WeatherStore

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if store.isLoading {
                ProgressView()
                    .controlSize(.small)
            }

            Text(store.statusText.isEmpty ? "Live weather from Open-Meteo" : store.statusText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.bar)
    }
}

private enum PlaceGroupingMode: String, CaseIterable, Identifiable {
    case region
    case timeZone

    var id: String { rawValue }

    var title: String {
        switch self {
        case .region: "Region"
        case .timeZone: "Time Zone"
        }
    }

    func groupTitle(for place: WeatherPlace) -> String {
        switch self {
        case .region:
            place.regionGroupTitle
        case .timeZone:
            place.timeZoneGroupTitle
        }
    }
}

private struct PlaceGroup: Identifiable {
    var id: String { title }
    var title: String
    var places: [WeatherPlace]
}

private extension WeatherPlace {
    var regionGroupTitle: String {
        if country == "United States" { return "United States" }

        guard let continent = timezone?.split(separator: "/").first.map(String.init), !continent.isEmpty else {
            return country ?? "Other Regions"
        }

        switch continent {
        case "America":
            return "Americas"
        case "Europe":
            return "Europe"
        case "Africa":
            return "Africa"
        case "Asia":
            return "Asia"
        case "Australia", "Pacific":
            return "Pacific / Oceania"
        case "Atlantic":
            return "Atlantic"
        default:
            return country ?? continent
        }
    }

    var timeZoneGroupTitle: String {
        guard let timezone, timezone != "auto", !timezone.isEmpty else {
            return "Local Time"
        }

        return timezone
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "/", with: " / ")
    }
}
