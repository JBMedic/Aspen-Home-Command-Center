import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var store: WeatherStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ProfileHeader()

                HStack(alignment: .top, spacing: 14) {
                    ProfilePreferencesCard()
                    ProfileSavedPlacesCard()
                }

                AlertPreferencesCard()
            }
            .frame(maxWidth: 1240, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .top)
            .padding(18)
        }
    }
}

private struct ProfileHeader: View {
    @EnvironmentObject private var store: WeatherStore

    var body: some View {
        HStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(store.appTheme == .military ? Color.green.opacity(0.22) : Color.accentColor.opacity(0.14))

                Image(systemName: store.appTheme == .military ? "scope" : "person.crop.circle.fill")
                    .font(.system(size: 42, weight: .semibold))
                    .foregroundStyle(store.appTheme.accentColor)
            }
            .frame(width: 90, height: 90)

            VStack(alignment: .leading, spacing: 8) {
                Text(store.profileName.isEmpty ? "Weather Profile" : store.profileName)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .lineLimit(1)

                Text("\(store.appTheme.title) mode · \(store.unit.title) · \(store.savedPlaces.count) saved places")
                    .font(.headline)
                    .foregroundStyle(.secondary)

                Text("Home weather context: \(store.selectedPlace.displayName), \(store.selectedPlace.subtitle)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()
        }
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(store.appTheme.panelStroke)
        }
    }
}

private struct ProfilePreferencesCard: View {
    @EnvironmentObject private var store: WeatherStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Profile")
                .font(.headline.bold())

            TextField("Profile name", text: $store.profileName)
                .textFieldStyle(.roundedBorder)

            Picker("Theme", selection: Binding(
                get: { store.appTheme },
                set: { store.setAppTheme($0) }
            )) {
                ForEach(AppDisplayTheme.allCases) { theme in
                    Label(theme.title, systemImage: theme.symbolName).tag(theme)
                }
            }
            .pickerStyle(.segmented)

            Picker("Units", selection: Binding(
                get: { store.unit },
                set: { store.setUnit($0) }
            )) {
                ForEach(TemperatureUnit.allCases) { unit in
                    Text(unit.title).tag(unit)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct ProfileSavedPlacesCard: View {
    @EnvironmentObject private var store: WeatherStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Saved Places")
                    .font(.headline.bold())

                Spacer()

                Text("\(store.savedPlaces.count)")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            if store.savedPlaces.isEmpty {
                Text("Save cities from the toolbar or city board.")
                    .foregroundStyle(.secondary)
                    .font(.callout)
            } else {
                ForEach(store.savedPlaces.prefix(6)) { place in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(place.displayName)
                                .font(.callout.weight(.semibold))
                            Text(place.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Button {
                            Task { await store.load(place: place) }
                        } label: {
                            Label("Open", systemImage: "arrow.up.right.circle")
                        }
                        .labelStyle(.iconOnly)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct AlertPreferencesCard: View {
    @EnvironmentObject private var store: WeatherStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Weather Watch")
                .font(.headline.bold())

            Toggle("Rain starting soon", isOn: $store.rainAlertsEnabled)
            Toggle("Thunderstorm and severe weather", isOn: $store.stormAlertsEnabled)
            Toggle("Stability mode", isOn: $store.stabilityModeEnabled)
            Toggle("Auto-refresh radar frames", isOn: $store.radarAutoRefreshEnabled)
                .disabled(store.stabilityModeEnabled)

            Text(store.stabilityModeEnabled ? "Stability mode keeps extra refreshes, radar auto-refresh, and decorative motion off until you need them." : "Notification delivery is not wired yet; these preferences are ready for the alert engine.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
