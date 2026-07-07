import Foundation
import Observation

/// Drives the Pac-Man chomp. Animates only while "active": during a usage refresh
/// (loading) or for a short burst (so a click reliably shows a chomp even when the
/// refresh finishes instantly). Idle, it rests on the closed mouth (phase 0).
@MainActor
@Observable
final class PirateAnimator {
    private(set) var phase = 0

    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var loading = false
    @ObservationIgnored private var burstEnd: Date?

    private static let frameInterval = 0.11

    /// Track the refresh state. A finished refresh leaves a short tail so a fast
    /// load still produces a visible chomp.
    func setLoading(_ value: Bool) {
        loading = value
        if value { ensureRunning() } else { chomp(for: 0.8) }
    }

    /// Force a visible chomp burst regardless of loading (e.g. on menu open).
    func chomp(for seconds: Double = 1.3) {
        let end = Date().addingTimeInterval(seconds)
        if let current = burstEnd, current > end { return }
        burstEnd = end
        ensureRunning()
    }

    func stop() {
        task?.cancel()
        task = nil
        loading = false
        burstEnd = nil
        phase = 0
    }

    private func ensureRunning() {
        guard task == nil else { return }
        task = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                self.phase &+= 1
                try? await Task.sleep(for: .seconds(Self.frameInterval))
                if Task.isCancelled || !self.shouldContinue() { break }
            }
            self?.phase = 0       // rest on the closed mouth
            self?.task = nil
        }
    }

    private func shouldContinue() -> Bool {
        if loading { return true }
        if let end = burstEnd, Date() < end { return true }
        return false
    }
}
