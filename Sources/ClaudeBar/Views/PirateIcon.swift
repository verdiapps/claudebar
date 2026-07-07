import AppKit

/// Chomp frames of the right-facing Pac-Man (eats toward the text on its right).
enum PacFrame {
    case closed  // full circle, mouth barely a slit
    case open    // wedge open ~30°
    case wide    // wedge wide open ~65°
}

/// Vector Pac-Man, drawn straight from the original SVG geometry (viewBox 330×330)
/// so it stays crisp at any menu-bar height and retina scale. No bundled image assets.
/// The pirate wears an eyepatch: a filled almond patch plus a diagonal strap band
/// running across the head (both clipped to the face circle).
enum PirateIcon {
    /// The signature yellow (#F9D949).
    static let faceColor = NSColor(srgbRed: 249 / 255, green: 217 / 255, blue: 73 / 255, alpha: 1)

    static func image(
        frame: PacFrame,
        face: NSColor = faceColor,
        ink: NSColor = .black,
        pointSize: CGFloat = 15
    ) -> NSImage {
        let image = NSImage(size: NSSize(width: pointSize, height: pointSize), flipped: true) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            // Flipped handler gives a top-left origin with y growing downward — matching SVG.
            // Scale the 330-unit artboard down to the requested point size.
            ctx.scaleBy(x: pointSize / 330, y: pointSize / 330)

            // Clip everything to the face circle (mouth slit / strap band run past the edge).
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: 0, y: 0, width: 330, height: 330))
            ctx.clip()

            // Yellow body: a full circle when closed, a wedge (pie minus slice) when open.
            ctx.setFillColor(face.cgColor)
            switch frame {
            case .closed:
                ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: 330, height: 330))
            case .open:
                ctx.addPath(openBodyPath)
                ctx.fillPath()
            case .wide:
                ctx.addPath(wideBodyPath)
                ctx.fillPath()
            }

            // Mouth slit (closed frame only — the open frames carry their mouth in the body shape).
            if frame == .closed {
                ctx.setStrokeColor(ink.cgColor)
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                ctx.setLineWidth(17)
                ctx.addPath(closedMouthPath)
                ctx.strokePath()
            }

            // Eyepatch: filled almond patch + strap band. Sits higher/left as the mouth opens.
            let open = frame != .closed
            ctx.setFillColor(ink.cgColor)
            ctx.addPath(open ? openPatchPath : closedPatchPath)
            ctx.fillPath()

            ctx.setStrokeColor(ink.cgColor)
            ctx.setLineCap(.butt)
            ctx.setLineJoin(.round)
            ctx.setLineWidth(15)
            ctx.addPath(open ? openStrapPath : closedStrapPath)
            ctx.strokePath()

            ctx.restoreGState()
            return true
        }
        image.isTemplate = false
        return image
    }

    // MARK: - Paths (transcribed from the SVG `d` attributes)

    /// Right-facing slit, mostly outside the circle so the clip leaves a thin closed mouth.
    private static var closedMouthPath: CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 382.907, y: 65.9997))
        p.addCurve(to: CGPoint(x: 403.42, y: 105.468), control1: CGPoint(x: 392.27, y: 77.6812), control2: CGPoint(x: 399.24, y: 91.0925))
        p.addCurve(to: CGPoint(x: 407.268, y: 149.782), control1: CGPoint(x: 407.6, y: 119.843), control2: CGPoint(x: 408.907, y: 134.901))
        p.addCurve(to: CGPoint(x: 393.864, y: 192.195), control1: CGPoint(x: 405.628, y: 164.662), control2: CGPoint(x: 401.074, y: 179.074))
        p.addCurve(to: CGPoint(x: 365.251, y: 226.25), control1: CGPoint(x: 386.655, y: 205.315), control2: CGPoint(x: 376.932, y: 216.887))
        p.addCurve(to: CGPoint(x: 325.782, y: 246.763), control1: CGPoint(x: 353.569, y: 235.613), control2: CGPoint(x: 340.158, y: 242.583))
        p.addCurve(to: CGPoint(x: 281.468, y: 250.611), control1: CGPoint(x: 311.407, y: 250.943), control2: CGPoint(x: 296.349, y: 252.251))
        p.addCurve(to: CGPoint(x: 239.055, y: 237.208), control1: CGPoint(x: 266.588, y: 248.971), control2: CGPoint(x: 252.176, y: 244.417))
        p.addCurve(to: CGPoint(x: 205, y: 208.594), control1: CGPoint(x: 225.935, y: 229.998), control2: CGPoint(x: 214.363, y: 220.275))
        return p
    }

    private static var openBodyPath: CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 316.91, y: 100.592))
        p.addCurve(to: CGPoint(x: 236.99, y: 16.5329), control1: CGPoint(x: 301.321, y: 63.8238), control2: CGPoint(x: 272.925, y: 33.9573))
        p.addCurve(to: CGPoint(x: 121.496, y: 5.83854), control1: CGPoint(x: 201.055, y: -0.891578), control2: CGPoint(x: 160.019, y: -4.6913))
        p.addCurve(to: CGPoint(x: 27.4993, y: 73.7938), control1: CGPoint(x: 82.9721, y: 16.3684), control2: CGPoint(x: 49.5749, y: 40.513))
        p.addCurve(to: CGPoint(x: 1.44895, y: 186.819), control1: CGPoint(x: 5.42369, y: 107.075), control2: CGPoint(x: -3.83206, y: 147.233))
        p.addCurve(to: CGPoint(x: 56.2173, y: 289.062), control1: CGPoint(x: 6.72997, y: 226.405), control2: CGPoint(x: 26.1893, y: 262.732))
        p.addCurve(to: CGPoint(x: 164.741, y: 330), control1: CGPoint(x: 86.2454, y: 315.392), control2: CGPoint(x: 124.804, y: 329.937))
        p.addCurve(to: CGPoint(x: 273.392, y: 289.403), control1: CGPoint(x: 204.677, y: 330.063), control2: CGPoint(x: 243.282, y: 315.638))
        p.addCurve(to: CGPoint(x: 328.482, y: 187.333), control1: CGPoint(x: 303.503, y: 263.168), control2: CGPoint(x: 323.076, y: 226.902))
        p.addLine(to: CGPoint(x: 165, y: 165))
        p.addLine(to: CGPoint(x: 316.91, y: 100.592))
        p.closeSubpath()
        return p
    }

    private static var wideBodyPath: CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 316.91, y: 100.592))
        p.addCurve(to: CGPoint(x: 247.824, y: 22.2933), control1: CGPoint(x: 302.965, y: 67.7018), control2: CGPoint(x: 278.722, y: 40.2257))
        p.addCurve(to: CGPoint(x: 145.567, y: 1.14837), control1: CGPoint(x: 216.926, y: 4.36089), control2: CGPoint(x: 181.043, y: -3.05913))
        p.addCurve(to: CGPoint(x: 51.0929, y: 45.6259), control1: CGPoint(x: 110.091, y: 5.35588), control2: CGPoint(x: 76.9389, y: 20.9636))
        p.addCurve(to: CGPoint(x: 2.23857, y: 137.913), control1: CGPoint(x: 25.2469, y: 70.2883), control2: CGPoint(x: 8.10329, y: 102.673))
        p.addCurve(to: CGPoint(x: 18.5702, y: 241.048), control1: CGPoint(x: -3.62615, y: 173.153), control2: CGPoint(x: 2.10481, y: 209.344))
        p.addCurve(to: CGPoint(x: 93.5469, y: 313.726), control1: CGPoint(x: 35.0355, y: 272.752), control2: CGPoint(x: 61.3458, y: 298.256))
        p.addCurve(to: CGPoint(x: 197.141, y: 326.839), control1: CGPoint(x: 125.748, y: 329.197), control2: CGPoint(x: 162.1, y: 333.798))
        p.addCurve(to: CGPoint(x: 287.862, y: 275.136), control1: CGPoint(x: 232.181, y: 319.881), control2: CGPoint(x: 264.016, y: 301.737))
        p.addLine(to: CGPoint(x: 165, y: 165))
        p.addLine(to: CGPoint(x: 316.91, y: 100.592))
        p.closeSubpath()
        return p
    }

    // MARK: - Eyepatch

    /// Filled eyepatch almond for the closed frame.
    private static var closedPatchPath: CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 159.877, y: 87.2203))
        p.addCurve(to: CGPoint(x: 217.592, y: 126.72), control1: CGPoint(x: 173.871, y: 115.28), control2: CGPoint(x: 190.304, y: 129.188))
        p.addCurve(to: CGPoint(x: 265.688, y: 59.6102), control1: CGPoint(x: 249.919, y: 123.796), control2: CGPoint(x: 260.317, y: 104.039))
        p.closeSubpath()
        return p
    }

    /// Eyepatch strap band (crosses the whole head; ends run off-canvas and are clipped).
    private static var closedStrapPath: CGPath {
        let p = CGMutablePath()
        // Strap: top-right off-canvas, across the patch, to bottom-left off-canvas.
        p.move(to: CGPoint(x: 433, y: 16))
        p.addCurve(to: CGPoint(x: 265.688, y: 59.6102), control1: CGPoint(x: 391.678, y: 26.7824), control2: CGPoint(x: 307.01, y: 48.8277))
        p.addCurve(to: CGPoint(x: 159.877, y: 87.2203), control1: CGPoint(x: 224.366, y: 70.3926), control2: CGPoint(x: 201.199, y: 76.4379))
        p.addLine(to: CGPoint(x: -81, y: 151.763))
        // Patch outline.
        p.move(to: CGPoint(x: 159.877, y: 87.2203))
        p.addCurve(to: CGPoint(x: 217.592, y: 126.72), control1: CGPoint(x: 173.871, y: 115.28), control2: CGPoint(x: 190.304, y: 129.188))
        p.addCurve(to: CGPoint(x: 265.688, y: 59.6102), control1: CGPoint(x: 249.919, y: 123.796), control2: CGPoint(x: 260.317, y: 104.039))
        // Patch chord.
        p.move(to: CGPoint(x: 159.877, y: 87.2203))
        p.addLine(to: CGPoint(x: 265.688, y: 59.6102))
        return p
    }

    /// Filled eyepatch almond for the open/wide frames (shifted higher/left).
    private static var openPatchPath: CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 114.4, y: 74.6322))
        p.addCurve(to: CGPoint(x: 180.099, y: 98.6105), control1: CGPoint(x: 134.907, y: 98.3527), control2: CGPoint(x: 154.272, y: 107.759))
        p.addCurve(to: CGPoint(x: 210.08, y: 21.6811), control1: CGPoint(x: 210.695, y: 87.7731), control2: CGPoint(x: 215.877, y: 66.0562))
        p.closeSubpath()
        return p
    }

    /// Eyepatch strap band for the open/wide frames.
    private static var openStrapPath: CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 361.383, y: -62))
        p.addCurve(to: CGPoint(x: 210.08, y: 21.6811), control1: CGPoint(x: 324.018, y: -41.3213), control2: CGPoint(x: 247.445, y: 1.00248))
        p.addCurve(to: CGPoint(x: 114.4, y: 74.6322), control1: CGPoint(x: 172.715, y: 42.3598), control2: CGPoint(x: 151.765, y: 53.9535))
        p.addLine(to: CGPoint(x: -102.993, y: 196.81))
        p.move(to: CGPoint(x: 114.4, y: 74.6322))
        p.addCurve(to: CGPoint(x: 180.099, y: 98.6105), control1: CGPoint(x: 134.907, y: 98.3527), control2: CGPoint(x: 154.272, y: 107.759))
        p.addCurve(to: CGPoint(x: 210.08, y: 21.6811), control1: CGPoint(x: 210.695, y: 87.7731), control2: CGPoint(x: 215.877, y: 66.0562))
        p.move(to: CGPoint(x: 114.4, y: 74.6322))
        p.addLine(to: CGPoint(x: 210.08, y: 21.6811))
        return p
    }
}
