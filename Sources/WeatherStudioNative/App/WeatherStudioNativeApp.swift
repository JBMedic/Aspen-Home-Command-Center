import AppKit
import SwiftUI

final class WeatherStudioAppDelegate: NSObject, NSApplicationDelegate {
    private let windowTitle = "Aspen Home Command Center"

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            self.normalizeInitialWindowSize()
        }
    }

    private func normalizeInitialWindowSize() {
        guard let window = NSApp.windows.first(where: { $0.title == windowTitle }) else { return }

        let currentSize = window.frame.size
        let preferredScreen = NSScreen.screens.first { screen in
            abs(screen.visibleFrame.minX) < 1 && screen.visibleFrame.width >= 1200
        } ?? NSScreen.main ?? NSScreen.screens.first
        let mainScreenFrame = preferredScreen?.visibleFrame
        let isOnMainScreen = mainScreenFrame?.contains(NSPoint(x: window.frame.midX, y: window.frame.midY)) ?? true
        guard currentSize.width > 1980 || currentSize.height > 1060 || currentSize.width < 1460 || !isOnMainScreen else {
            return
        }

        window.setContentSize(NSSize(width: 1560, height: 900))

        if let screenFrame = mainScreenFrame {
            let windowSize = window.frame.size
            let origin = NSPoint(
                x: screenFrame.midX - windowSize.width / 2,
                y: screenFrame.midY - windowSize.height / 2
            )
            window.setFrameOrigin(origin)
        }

        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }
}

@main
struct WeatherStudioNativeApp: App {
    @NSApplicationDelegateAdaptor(WeatherStudioAppDelegate.self) private var appDelegate
    @StateObject private var store = WeatherStore()

    var body: some Scene {
        WindowGroup("Aspen Home Command Center") {
            ContentView()
                .environmentObject(store)
                .frame(minWidth: 1280, minHeight: 740)
        }
        .defaultSize(width: 1560, height: 900)
        .commands {
            CommandMenu("Weather") {
                Button("Refresh") {
                    Task { await store.refresh() }
                }
                .keyboardShortcut("r", modifiers: [.command])
                .disabled(store.isLoading)

                Button(store.isSelectedPlaceSaved ? "Remove Saved Place" : "Save Place") {
                    store.toggleSavedSelectedPlace()
                }
                .keyboardShortcut("s", modifiers: [.command])

                Divider()

                Button("Use Current Location") {
                    Task { await store.useCurrentLocation() }
                }
                .keyboardShortcut("l", modifiers: [.command, .shift])

                Divider()

                Button("Regular Mode") {
                    store.setAppTheme(.regular)
                }
                .keyboardShortcut("1", modifiers: [.command, .option])

                Button("Military Mode") {
                    store.setAppTheme(.military)
                }
                .keyboardShortcut("2", modifiers: [.command, .option])
            }
        }

        Settings {
            SettingsView()
                .environmentObject(store)
        }
    }
}
