import Foundation
import Observation
import ServiceManagement

enum DisplayStyle: String, CaseIterable, Identifiable {
    case claudePercent  // "Claude 24%"
    case percentOnly    // "24%"
    case dotPercent     // "● 24%"

    var id: String { rawValue }

    var example: String {
        switch self {
        case .claudePercent: return "Claude 24%"
        case .percentOnly: return "24%"
        case .dotPercent: return "● 24%"
        }
    }
}

enum RefreshInterval: Double, CaseIterable, Identifiable {
    case thirtySeconds = 30
    case oneMinute = 60
    case fiveMinutes = 300

    var id: Double { rawValue }

    var title: String {
        switch self {
        case .thirtySeconds: return "30 seconds"
        case .oneMinute: return "1 minute"
        case .fiveMinutes: return "5 minutes"
        }
    }
}

@MainActor
@Observable
final class SettingsStore {
    private static let defaults = UserDefaults.standard

    var displayStyle: DisplayStyle {
        didSet { Self.defaults.set(displayStyle.rawValue, forKey: "displayStyle") }
    }
    var showPercent: Bool {
        didSet { Self.defaults.set(showPercent, forKey: "showPercent") }
    }
    var showRemainingTime: Bool {
        didSet { Self.defaults.set(showRemainingTime, forKey: "showRemainingTime") }
    }
    var showGraph: Bool {
        didSet { Self.defaults.set(showGraph, forKey: "showGraph") }
    }
    var showPirate: Bool {
        didSet { Self.defaults.set(showPirate, forKey: "showPirate") }
    }
    var autoRefresh: Bool {
        didSet { Self.defaults.set(autoRefresh, forKey: "autoRefresh") }
    }
    var refreshInterval: RefreshInterval {
        didSet { Self.defaults.set(refreshInterval.rawValue, forKey: "refreshInterval") }
    }
    var notifyAt80: Bool {
        didSet { Self.defaults.set(notifyAt80, forKey: "notifyAt80") }
    }
    var notifyAt95: Bool {
        didSet { Self.defaults.set(notifyAt95, forKey: "notifyAt95") }
    }
    var notifyOnReset: Bool {
        didSet { Self.defaults.set(notifyOnReset, forKey: "notifyOnReset") }
    }

    init() {
        let d = Self.defaults
        displayStyle = DisplayStyle(rawValue: d.string(forKey: "displayStyle") ?? "") ?? .claudePercent
        showPercent = d.object(forKey: "showPercent") as? Bool ?? true
        showRemainingTime = d.object(forKey: "showRemainingTime") as? Bool ?? true
        showGraph = d.object(forKey: "showGraph") as? Bool ?? true
        showPirate = d.object(forKey: "showPirate") as? Bool ?? true
        autoRefresh = d.object(forKey: "autoRefresh") as? Bool ?? true
        refreshInterval = RefreshInterval(rawValue: d.double(forKey: "refreshInterval")) ?? .thirtySeconds
        notifyAt80 = d.object(forKey: "notifyAt80") as? Bool ?? true
        notifyAt95 = d.object(forKey: "notifyAt95") as? Bool ?? true
        notifyOnReset = d.object(forKey: "notifyOnReset") as? Bool ?? true
    }

    // MARK: Launch at login (requires running as a .app bundle)

    var isBundled: Bool { Bundle.main.bundleIdentifier != nil }

    var launchAtLogin: Bool {
        get { isBundled && SMAppService.mainApp.status == .enabled }
        set {
            guard isBundled else { return }
            do {
                if newValue {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                NSLog("ClaudeBar: launch-at-login toggle failed: \(error)")
            }
        }
    }
}
