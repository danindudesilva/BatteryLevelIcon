import AppKit

/// The menu bar image, built from Apple's standard headphones symbol.
enum HeadphonesIcon {
    private static let height: CGFloat = 18
    private static let badgeSize: CGFloat = 10
    private static let badgeGap: CGFloat = 3

    /// A low battery is red; otherwise macOS tints the image to suit the menu bar.
    static func menuBarImage(isConnected: Bool, isLow: Bool) -> NSImage {
        let symbol = headphonesSymbol(color: isLow ? .systemRed : .black)
        let width = isConnected ? symbol.size.width : symbol.size.width + badgeGap + badgeSize
        let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { _ in
            let origin = NSPoint(x: 0, y: (height - symbol.size.height) / 2)
            symbol.draw(
                in: NSRect(origin: origin, size: symbol.size),
                from: .zero, operation: .sourceOver, fraction: isConnected ? 1 : 0.4
            )
            if !isConnected {
                let badge = NSRect(
                    x: symbol.size.width + badgeGap, y: (height - badgeSize) / 2,
                    width: badgeSize, height: badgeSize
                )
                drawAlertBadge(in: badge, color: .black.withAlphaComponent(0.75))
            }
            return true
        }
        image.isTemplate = !isLow
        return image
    }

    private static func headphonesSymbol(color: NSColor) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
            .applying(NSImage.SymbolConfiguration(paletteColors: [color]))
        return NSImage(systemSymbolName: "headphones", accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration) ?? NSImage()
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
