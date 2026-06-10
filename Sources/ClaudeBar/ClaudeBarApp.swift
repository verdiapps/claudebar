import SwiftUI
import AppKit

@main
struct ClaudeBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @State private var settings: SettingsStore
    @State private var usage: UsageService

    init() {
        let settings = SettingsStore()
        let usage = UsageService(
            settings: settings,
            history: HistoryStore(),
            notifications: NotificationService(settings: settings)
        )
        _settings = State(initialValue: settings)
        _usage = State(initialValue: usage)
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContentView(usage: usage, settings: settings)
        } label: {
            StatusLabel(usage: usage, settings: settings)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(settings: settings, usage: usage)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Menu-bar-only app: no Dock icon, even when run unbundled.
        NSApp.setActivationPolicy(.accessory)
    }
}
