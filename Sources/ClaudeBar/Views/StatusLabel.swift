import SwiftUI
import AppKit

/// Menu bar label. SwiftUI strips colors from MenuBarExtra labels, so the
/// label is rendered into an NSImage. With Pac-Man shown the image is a colored,
/// non-template image (it's yellow); without it we fall back to a template image
/// below 50% so the text adapts to the menu bar appearance.
struct StatusLabel: View {
    var usage: UsageService
    var settings: SettingsStore

    @State private var animator = PirateAnimator()

    var body: some View {
        Image(nsImage: renderImage())
            .onChange(of: usage.isRefreshing) { _, refreshing in
                guard settings.showPirate else { return }
                animator.setLoading(refreshing)
            }
            .onChange(of: settings.showPirate) { _, show in
                if !show { animator.stop() }
            }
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

    /// Chomp cycle: closed → open → wide → open. Idle, the animator rests on phase 0.
    private var currentFrame: PacFrame {
        let sequence: [PacFrame] = [.closed, .open, .wide, .open]
        return sequence[animator.phase % sequence.count]
    }

    /// Menu bar text color when not tinted by a usage level. ImageRenderer paints
    /// colors literally, so resolve light/dark ourselves against the system appearance.
    private func adaptiveTextColor() -> NSColor {
        let isDark = NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        return isDark ? .white : .black
    }

    @MainActor
    private func renderImage() -> NSImage {
        let color = levelColor
        let showPirate = settings.showPirate
        let textColor = color ?? (showPirate ? adaptiveTextColor() : .black)

        let content = HStack(spacing: 3.5) {
            if showPirate {
                Image(nsImage: PirateIcon.image(frame: currentFrame, pointSize: 15))
                    .interpolation(.high)
            }
            Text(labelText)
                .font(.system(size: 12.5, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(Color(nsColor: textColor))
        }

        let renderer = ImageRenderer(content: content)
        renderer.scale = 2
        guard let cgImage = renderer.cgImage else { return NSImage() }
        let image = NSImage(
            cgImage: cgImage,
            size: NSSize(width: CGFloat(cgImage.width) / 2, height: CGFloat(cgImage.height) / 2)
        )
        // A colored Pac-Man can't be a template image; without it keep the old
        // template behavior so the text adapts to the menu bar appearance.
        image.isTemplate = !showPirate && (color == nil)
        return image
    }
}
