import Foundation
import Observation

struct HistoryPoint: Codable, Identifiable, Sendable {
    let date: Date
    let fiveHour: Double
    let sevenDay: Double?

    var id: Date { date }
}

/// Local usage history, persisted to Application Support. Keeps 7 days.
@MainActor
@Observable
final class HistoryStore {
    private(set) var points: [HistoryPoint] = []

    private static let maxAge: TimeInterval = 7 * 24 * 3600
    /// Avoid bloating history when polling every 30 s: keep at most one point per 5 minutes.
    private static let minSpacing: TimeInterval = 300

    private let fileURL: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appending(path: "ClaudeBar", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appending(path: "history.json")
    }()

    init() {
        load()
    }

    func record(_ snapshot: UsageSnapshot) {
        if let last = points.last,
           snapshot.fetchedAt.timeIntervalSince(last.date) < Self.minSpacing,
           abs(last.fiveHour - snapshot.fiveHour) < 1 {
            return
        }
        points.append(HistoryPoint(
            date: snapshot.fetchedAt,
            fiveHour: snapshot.fiveHour,
            sevenDay: snapshot.sevenDay
        ))
        prune()
        save()
    }

    var last24Hours: [HistoryPoint] {
        let cutoff = Date.now.addingTimeInterval(-24 * 3600)
        return points.filter { $0.date >= cutoff }
    }

    /// Max usage per hour over the last 24 hours, for the mini chart.
    func hourlyBuckets() -> [(date: Date, value: Double)] {
        bucketed(last24Hours, component: .hour)
    }

    /// Max usage per day over the last 7 days.
    func dailyBuckets() -> [(date: Date, value: Double)] {
        bucketed(points, component: .day)
    }

    private func bucketed(_ source: [HistoryPoint], component: Calendar.Component) -> [(date: Date, value: Double)] {
        let calendar = Calendar.current
        var buckets: [Date: Double] = [:]
        for point in source {
            guard let start = calendar.dateInterval(of: component, for: point.date)?.start else { continue }
            buckets[start] = max(buckets[start] ?? 0, point.fiveHour)
        }
        return buckets.sorted { $0.key < $1.key }.map { (date: $0.key, value: $0.value) }
    }

    private func prune() {
        let cutoff = Date.now.addingTimeInterval(-Self.maxAge)
        points.removeAll { $0.date < cutoff }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([HistoryPoint].self, from: data) else { return }
        points = decoded
        prune()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(points) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
