import Foundation
import UserNotifications

/// Posts local notifications at 80% / 95% usage and after a limit reset.
/// UNUserNotificationCenter requires a real app bundle, so everything is
/// no-op when running unbundled (e.g. via `swift run`).
@MainActor
final class NotificationService {
    private let settings: SettingsStore

    private var notified80 = false
    private var notified95 = false
    private var previousPercent: Double?
    private var previousResetsAt: Date?

    init(settings: SettingsStore) {
        self.settings = settings
    }

    private var isAvailable: Bool { Bundle.main.bundleIdentifier != nil }

    func process(_ snapshot: UsageSnapshot) {
        defer {
            previousPercent = snapshot.fiveHour
            previousResetsAt = snapshot.fiveHourResetsAt
        }
        guard isAvailable else { return }

        // Limit reset: the reset timestamp moved forward and usage dropped.
        let didReset: Bool = {
            guard let prevReset = previousResetsAt, let prevPercent = previousPercent else { return false }
            let resetAdvanced = (snapshot.fiveHourResetsAt ?? prevReset) > prevReset
            let usageDropped = snapshot.fiveHour < prevPercent - 10
            return resetAdvanced && usageDropped
        }()

        if didReset {
            notified80 = false
            notified95 = false
            if settings.notifyOnReset {
                post(title: "Claude limit reset",
                     body: "Your usage limit has been reset. Current usage: \(snapshot.percent)%.")
            }
            return
        }

        if snapshot.fiveHour >= 95, !notified95 {
            notified95 = true
            notified80 = true
            if settings.notifyAt95 {
                post(title: "Claude usage at \(snapshot.percent)%",
                     body: "You are about to hit your usage limit.")
            }
        } else if snapshot.fiveHour >= 80, !notified80 {
            notified80 = true
            if settings.notifyAt80 {
                post(title: "Claude usage at \(snapshot.percent)%",
                     body: "You have used most of your current limit.")
            }
        }
    }

    private func post(title: String, body: String) {
        Task {
            let center = UNUserNotificationCenter.current()
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
            try? await center.add(request)
        }
    }
}
