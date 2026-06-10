import SwiftUI
import AppKit

struct MenuContentView: View {
    var usage: UsageService
    var settings: SettingsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            if let snapshot = usage.snapshot {
                usageSection(snapshot)
                if settings.showGraph {
                    HistoryChartView(history: usage.history)
                }
            } else if let error = usage.lastError {
                errorView(error)
            } else {
                HStack {
                    Spacer()
                    ProgressView().controlSize(.small)
                    Spacer()
                }
                .padding(.vertical, 16)
            }

            Divider()
            actions
        }
        .padding(14)
        .frame(width: 300)
        .task { await usage.refresh() }
    }

    // MARK: Header

    private var header: some View {
        HStack {
            Text("Claude Usage")
                .font(.headline)
            Spacer()
            if usage.isRefreshing {
                ProgressView().controlSize(.mini)
            } else if let updated = usage.lastUpdated {
                Text(updated, format: .relative(presentation: .named))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    // MARK: Usage

    private func usageSection(_ snapshot: UsageSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            UsageGauge(percent: snapshot.fiveHour, level: usage.level)

            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 5) {
                GridRow {
                    Text("Current usage").foregroundStyle(.secondary)
                    Text("\(snapshot.percent)%")
                        .fontWeight(.medium)
                        .gridColumnAlignment(.trailing)
                }
                GridRow {
                    Text("Estimated remaining").foregroundStyle(.secondary)
                    Text("\(snapshot.remainingPercent)%").fontWeight(.medium)
                }
                if settings.showRemainingTime, let resetsAt = snapshot.fiveHourResetsAt {
                    GridRow {
                        Text("Next reset").foregroundStyle(.secondary)
                        CountdownText(target: resetsAt).fontWeight(.medium)
                    }
                }
                if let week = snapshot.sevenDay {
                    GridRow {
                        Text("Weekly usage").foregroundStyle(.secondary)
                        Text("\(Int(week.rounded()))%").fontWeight(.medium)
                    }
                }
                if let extra = snapshot.extraUsage, extra.isEnabled,
                   let used = extra.usedCredits, let limit = extra.monthlyLimit, limit > 0 {
                    GridRow {
                        Text("Extra usage").foregroundStyle(.secondary)
                        Text("$\(used / 100, specifier: "%.0f") / $\(limit / 100, specifier: "%.0f")")
                            .fontWeight(.medium)
                    }
                }
            }
            .font(.callout)
        }
    }

    private func errorView(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.yellow)
            Text(message)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
    }

    // MARK: Actions

    private var actions: some View {
        VStack(alignment: .leading, spacing: 2) {
            MenuRowButton(title: "Open Claude", systemImage: "arrow.up.forward.app") {
                closePanel()
                NSWorkspace.shared.open(URL(string: "https://claude.ai")!)
            }
            MenuRowButton(title: "Refresh", systemImage: "arrow.clockwise") {
                Task { await usage.refresh() }
            }
            SettingsLink {
                MenuRowLabel(title: "Settings…", systemImage: "gearshape")
            }
            .buttonStyle(MenuRowButtonStyle())
            .simultaneousGesture(TapGesture().onEnded {
                closePanel()
                NSApp.activate(ignoringOtherApps: true)
            })
            MenuRowButton(title: "Quit ClaudeBar", systemImage: "power") {
                NSApp.terminate(nil)
            }
        }
    }

    private func closePanel() {
        NSApp.keyWindow?.close()
    }
}

// MARK: - Gauge

struct UsageGauge: View {
    let percent: Double
    let level: UsageLevel

    private var color: Color {
        switch level {
        case .normal: return .accentColor
        case .elevated: return .yellow
        case .high: return .orange
        case .critical: return .red
        }
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.quaternary)
                Capsule()
                    .fill(color.gradient)
                    .frame(width: max(8, proxy.size.width * min(percent, 100) / 100))
            }
        }
        .frame(height: 8)
        .animation(.smooth, value: percent)
    }
}

// MARK: - Countdown ("2h 18m"), ticks every minute

struct CountdownText: View {
    let target: Date

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            Text(Self.format(from: context.date, to: target))
        }
    }

    static func format(from now: Date, to target: Date) -> String {
        let seconds = Int(target.timeIntervalSince(now))
        guard seconds > 0 else { return "now" }
        let days = seconds / 86_400
        let hours = (seconds % 86_400) / 3600
        let minutes = (seconds % 3600) / 60
        if days > 0 { return "\(days)d \(hours)h" }
        if hours > 0 { return "\(hours)h \(minutes)m" }
        return "\(minutes)m"
    }
}

// MARK: - Menu row buttons

struct MenuRowLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .frame(width: 16)
                .foregroundStyle(.secondary)
            Text(title)
            Spacer()
        }
        .contentShape(Rectangle())
    }
}

struct MenuRowButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            MenuRowLabel(title: title, systemImage: systemImage)
        }
        .buttonStyle(MenuRowButtonStyle())
    }
}

struct MenuRowButtonStyle: ButtonStyle {
    @State private var isHovering = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.vertical, 5)
            .padding(.horizontal, 8)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isHovering ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear))
            )
            .opacity(configuration.isPressed ? 0.6 : 1)
            .onHover { isHovering = $0 }
    }
}
