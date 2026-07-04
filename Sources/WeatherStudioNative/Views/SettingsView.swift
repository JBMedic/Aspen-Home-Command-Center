import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: WeatherStore

    var body: some View {
        TabView {
            Form {
                TextField("Profile name", text: $store.profileName)

                Picker("Theme", selection: Binding(
                    get: { store.appTheme },
                    set: { store.setAppTheme($0) }
                )) {
                    ForEach(AppDisplayTheme.allCases) { theme in
                        Text(theme.title).tag(theme)
                    }
                }
                .pickerStyle(.radioGroup)

                Picker("Temperature Unit", selection: Binding(
                    get: { store.unit },
                    set: { store.setUnit($0) }
                )) {
                    ForEach(TemperatureUnit.allCases) { unit in
                        Text(unit.title).tag(unit)
                    }
                }
                .pickerStyle(.radioGroup)
            }
            .tabItem { Label("Profile", systemImage: "person.crop.circle") }

            Form {
                Toggle("Rain starting soon", isOn: $store.rainAlertsEnabled)
                Toggle("Thunderstorm and severe weather", isOn: $store.stormAlertsEnabled)
                Toggle("Stability mode", isOn: $store.stabilityModeEnabled)
                Toggle("Auto-refresh radar frames", isOn: $store.radarAutoRefreshEnabled)
                    .disabled(store.stabilityModeEnabled)

                Text(store.stabilityModeEnabled ? "Stability mode keeps extra refreshes, radar auto-refresh, and decorative motion off until you need them." : "Notification delivery is not wired yet; these preferences are ready for the alert engine.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .tabItem { Label("Alerts", systemImage: "bell.badge") }

            Form {
                Text("Weather data is fetched live from Open-Meteo. Radar frames use RainViewer. Saved places, profile, theme, and alert preferences stay local on this Mac.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .tabItem { Label("Data", systemImage: "externaldrive.badge.checkmark") }
        }
        .frame(width: 460, height: 300)
        .preferredColorScheme(store.appTheme.colorScheme)
    }
}
