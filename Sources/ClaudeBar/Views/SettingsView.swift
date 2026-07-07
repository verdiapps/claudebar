import SwiftUI

struct SettingsView: View {
    @Bindable var settings: SettingsStore
    var usage: UsageService

    var body: some View {
        Form {
            Section("Menu Bar") {
                Picker("Display style", selection: $settings.displayStyle) {
                    ForEach(DisplayStyle.allCases) { style in
                        Text(style.example).tag(style)
                    }
                }
                Toggle("Show pirate", isOn: $settings.showPirate)
                Toggle("Show percent", isOn: $settings.showPercent)
                Toggle("Show time until reset", isOn: $settings.showRemainingTime)
                Toggle("Show usage graph", isOn: $settings.showGraph)
            }

            Section("Updates") {
                Toggle("Refresh automatically", isOn: $settings.autoRefresh)
                Picker("Refresh interval", selection: $settings.refreshInterval) {
                    ForEach(RefreshInterval.allCases) { interval in
                        Text(interval.title).tag(interval)
                    }
                }
                .disabled(!settings.autoRefresh)
            }

            Section("Notifications") {
                Toggle("Notify at 80% usage", isOn: $settings.notifyAt80)
                Toggle("Notify at 95% usage", isOn: $settings.notifyAt95)
                Toggle("Notify when limit resets", isOn: $settings.notifyOnReset)
                if !settings.isBundled {
                    Text("Notifications require running as ClaudeBar.app (see `make install`).")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                Toggle("Launch at login", isOn: Binding(
                    get: { settings.launchAtLogin },
                    set: { settings.launchAtLogin = $0 }
                ))
                .disabled(!settings.isBundled)
            }
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            NSApp.activate(ignoringOtherApps: true)
        }
        .onChange(of: settings.refreshInterval) { usage.restartPolling() }
        .onChange(of: settings.autoRefresh) { usage.restartPolling() }
    }
}
