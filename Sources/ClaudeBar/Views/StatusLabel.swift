import SwiftUI
import AppKit

/// Menu bar label. SwiftUI strips colors from MenuBarExtra labels, so the
/// label is rendered into an NSImage: a template image below 50% (adapts to
/// menu bar appearance) and a colored, non-template image above thresholds.
struct StatusLabel: View {
    var usage: UsageService
    var settings: SettingsStore

    var body: some View {
        Image(nsImage: renderImage())
    }

    private var labelText: String {
        let percent = usage.snapshot.map { "\($0.percent)%" } ?? "–"
        guard settings.showPercent else {
            return settings.displayStyle == .dotPercent ? "●" : "Claude"
        }
        switch settings.displayStyle {
        case .claudePercent: return "Claude \(percent)"
        case .percentOnly: return percent
        case .dotPercent: return "● \(percent)"
        }
    }

    private var levelColor: NSColor? {
        guard usage.snapshot != nil else { return nil }
        switch usage.level {
        case .normal: return nil
        case .elevated: return .systemYellow
        case .high: return .systemOrange
        case .critical: return .systemRed
        }
    }

    @MainActor
    private func renderImage() -> NSImage {
        let color = levelColor
        let content = Text(labelText)
            .font(.system(size: 12.5, weight: .medium))
            .monospacedDigit()
            .foregroundStyle(color.map { Color(nsColor: $0) } ?? .black)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 2
        guard let cgImage = renderer.cgImage else { return NSImage() }
        let image = NSImage(
            cgImage: cgImage,
            size: NSSize(width: CGFloat(cgImage.width) / 2, height: CGFloat(cgImage.height) / 2)
        )
        image.isTemplate = (color == nil)
        return image
    }
}
