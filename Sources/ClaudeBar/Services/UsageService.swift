import Foundation
import Observation

/// Central state: fetches usage, drives polling, feeds history and notifications.
@MainActor
@Observable
final class UsageService {
    private(set) var snapshot: UsageSnapshot?
    private(set) var lastError: String?
    private(set) var lastUpdated: Date?
    private(set) var isRefreshing = false

    let settings: SettingsStore
    let history: HistoryStore
    private let notifications: NotificationService
    private let reader = ClaudeSessionReader()
    private var pollTask: Task<Void, Never>?

    init(settings: SettingsStore, history: HistoryStore, notifications: NotificationService) {
        self.settings = settings
        self.history = history
        self.notifications = notifications
        startPolling()
    }

    var level: UsageLevel {
        UsageLevel(percent: snapshot?.fiveHour ?? 0)
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let response = try await reader.fetchUsage()
            let snapshot = UsageSnapshot(response: response)
            self.snapshot = snapshot
            lastUpdated = .now
            lastError = nil
            history.record(snapshot)
            notifications.process(snapshot)
        } catch {
            lastError = error.localizedDescription
        }
    }

    func restartPolling() {
        startPolling()
    }

    private func startPolling() {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                if self.settings.autoRefresh || self.snapshot == nil {
                    await self.refresh()
                }
                let interval = self.settings.refreshInterval.rawValue
                try? await Task.sleep(for: .seconds(interval))
            }
        }
    }
}
