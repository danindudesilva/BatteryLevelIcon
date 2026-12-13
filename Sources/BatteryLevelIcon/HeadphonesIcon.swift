import AppKit

/// Original line art of over-ear headphones in the style of the soundcore Q20i:
/// a broad padded headband, slim arms and tall oval ear cups.
enum HeadphonesIcon {
    /// Side length of the square the artwork is designed on.
    private static let designSize: CGFloat = 18
    private static let badgeSize: CGFloat = 10
    private static let badgeGap: CGFloat = 3

    /// The menu bar image. A low battery is red; otherwise macOS tints the
    /// image to suit the menu bar.
    static func menuBarImage(isConnected: Bool, isLow: Bool) -> NSImage {
        let width = isConnected ? designSize : designSize + badgeGap + badgeSize
        let image = NSImage(size: NSSize(width: width, height: designSize), flipped: false) { _ in
            let color = isLow ? NSColor.systemRed : NSColor.black
            let art = NSRect(x: 0, y: 0, width: designSize, height: designSize)
            draw(in: art, color: isConnected ? color : color.withAlphaComponent(0.4))
            if !isConnected {
                let badge = NSRect(
                    x: designSize + badgeGap, y: (designSize - badgeSize) / 2,
                    width: badgeSize, height: badgeSize
                )
                drawAlertBadge(in: badge, color: color.withAlphaComponent(0.75))
            }
            return true
        }
        image.isTemplate = !isLow
        return image
    }

    /// Draws the headphones scaled to fill `rect`.
    static func draw(in rect: NSRect, color: NSColor) {
        guard let context = NSGraphicsContext.current else { return }
        context.saveGraphicsState()
        defer { context.restoreGraphicsState() }

        let transform = NSAffineTransform()
        transform.translateX(by: rect.minX, yBy: rect.minY)
        transform.scaleX(by: rect.width / designSize, yBy: rect.height / designSize)
        transform.concat()

        // A transparency layer keeps overlapping shapes even when dimmed.
        context.cgContext.setAlpha(color.alphaComponent)
        context.cgContext.beginTransparencyLayer(auxiliaryInfo: nil)
        defer { context.cgContext.endTransparencyLayer() }
        color.withAlphaComponent(1).set()

        let arms = NSBezierPath()
        arms.move(to: NSPoint(x: 3.1, y: 7))
        arms.line(to: NSPoint(x: 3.1, y: 9.6))
        arms.appendArc(withCenter: NSPoint(x: 9, y: 9.6), radius: 5.9, startAngle: 180, endAngle: 0, clockwise: true)
        arms.line(to: NSPoint(x: 14.9, y: 7))
        arms.lineWidth = 1.3
        arms.stroke()

        let headband = NSBezierPath()
        headband.appendArc(withCenter: NSPoint(x: 9, y: 9.6), radius: 6.1, startAngle: 150, endAngle: 30, clockwise: true)
        headband.lineWidth = 2.4
        headband.lineCapStyle = .round
        headband.stroke()

        drawCup(center: NSPoint(x: 3.9, y: 5.6), tilt: -8)
        drawCup(center: NSPoint(x: 14.1, y: 5.6), tilt: 8)
    }

    private static func drawCup(center: NSPoint, tilt: CGFloat) {
        let cup = NSBezierPath(ovalIn: NSRect(x: -2.3, y: -4.2, width: 4.6, height: 8.4))
        let transform = NSAffineTransform()
        transform.translateX(by: center.x, yBy: center.y)
        transform.rotate(byDegrees: tilt)
        cup.transform(using: transform as AffineTransform)
        cup.fill()
    }

    private static func drawAlertBadge(in rect: NSRect, color: NSColor) {
        color.set()
        let circle = NSBezierPath(ovalIn: rect.insetBy(dx: 0.6, dy: 0.6))
        circle.lineWidth = 1.1
        circle.stroke()

        let stem = NSRect(x: rect.midX - 0.6, y: rect.midY - 0.6, width: 1.2, height: 3.2)
        NSBezierPath(roundedRect: stem, xRadius: 0.6, yRadius: 0.6).fill()
        NSBezierPath(ovalIn: NSRect(x: rect.midX - 0.7, y: rect.midY - 2.8, width: 1.4, height: 1.4)).fill()
    }
}
