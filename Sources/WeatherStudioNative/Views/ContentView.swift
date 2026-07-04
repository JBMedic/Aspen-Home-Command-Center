import AppKit
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: WeatherStore
    @State private var selectedSection: WeatherWorkspaceSection = .workspaces

    var body: some View {
        HStack(spacing: 0) {
            AppWorkspaceSidebarView(selectedSection: $selectedSection)
                .frame(width: 340)

            Divider()

            WeatherDetailView(selectedSection: $selectedSection)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle("Aspen Home Command Center")
        .toolbar {
            WeatherToolbar()
        }
        .preferredColorScheme(store.appTheme.colorScheme)
        .task {
            await store.bootstrap()
            await store.monitorAlarms()
        }
        .onChange(of: store.emergencyWarning?.id) { warningID in
            guard warningID != nil else { return }
            NSSound.beep()
            NSApp.requestUserAttention(.criticalRequest)
        }
        .onChange(of: store.ringingAlarm?.id) { alarmID in
            guard alarmID != nil else { return }
            NSSound.beep()
            NSApp.requestUserAttention(.criticalRequest)
        }
        .sheet(
            item: Binding(
                get: { store.emergencyWarning },
                set: { warning in
                    if warning == nil {
                        store.acknowledgeEmergencyWarning()
                    } else {
                        store.emergencyWarning = warning
                    }
                }
            )
        ) { warning in
            EmergencyWarningPopup(
                warning: warning,
                acknowledge: {
                    store.acknowledgeEmergencyWarning()
                },
                refreshAlerts: {
                    Task { await store.loadAlertFeed() }
                }
            )
        }
        .alert(
            "Aspen Home Command Center",
            isPresented: Binding(
                get: { store.lastError != nil },
                set: { if !$0 { store.lastError = nil } }
            )
        ) {
            Button("OK") {
                store.lastError = nil
            }
        } message: {
            Text(store.lastError ?? "")
        }
        .alert(
            "Weather Alarm",
            isPresented: Binding(
                get: { store.ringingAlarm != nil },
                set: { if !$0 { store.stopRingingAlarm() } }
            )
        ) {
            Button("Snooze 10 min") {
                store.snoozeRingingAlarm()
            }

            Button("Stop", role: .cancel) {
                store.stopRingingAlarm()
            }
        } message: {
            if let alarm = store.ringingAlarm {
                Text("\(alarm.title)\n\(alarm.placeName) · \(alarm.timeZoneIdentifier.replacingOccurrences(of: "_", with: " "))")
            } else {
                Text("Alarm")
            }
        }
    }
}

struct WeatherToolbar: ToolbarContent {
    @EnvironmentObject private var store: WeatherStore

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            TextField("Search city or ZIP", text: $store.searchText)
                .textFieldStyle(.roundedBorder)
                .frame(width: 240)
                .onSubmit {
                    Task { await store.search() }
                }

            Button {
                Task { await store.search() }
            } label: {
                Label("Search", systemImage: "magnifyingglass")
            }
            .help("Search")
            .disabled(store.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            Button {
                Task { await store.useCurrentLocation() }
            } label: {
                Label("Use Current Location", systemImage: "location.fill")
            }
            .help("Use current location")

            Button {
                store.toggleSavedSelectedPlace()
            } label: {
                Label(store.isSelectedPlaceSaved ? "Remove Saved Place" : "Save Place", systemImage: store.isSelectedPlaceSaved ? "bookmark.fill" : "bookmark")
            }
            .help(store.isSelectedPlaceSaved ? "Remove saved place" : "Save place")

            Picker("Units", selection: Binding(
                get: { store.unit },
                set: { store.setUnit($0) }
            )) {
                ForEach(TemperatureUnit.allCases) { unit in
                    Text(unit.shortTitle).tag(unit)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 84)

            Picker("Theme", selection: Binding(
                get: { store.appTheme },
                set: { store.setAppTheme($0) }
            )) {
                ForEach(AppDisplayTheme.allCases) { theme in
                    Image(systemName: theme.symbolName).tag(theme)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 84)

            Button {
                Task { await store.refresh() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .help("Refresh forecast")
            .disabled(store.isLoading)
        }
    }
}
