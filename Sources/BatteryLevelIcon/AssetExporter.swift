import AppKit
import BatteryCore

/// Renders the app icon for `scripts/build-app.sh` and the README preview.
@MainActor
enum AssetExporter {
    static func exportAppIcon(to directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for points in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let suffix = scale == 2 ? "@2x" : ""
                let file = directory.appendingPathComponent("icon_\(points)x\(points)\(suffix).png")
                try writePNG(size: NSSize(width: points * scale, height: points * scale), to: file, draw: drawAppIcon)
            }
        }
    }

    /// Every state on light and dark menu bars, at 4x size.
    static func exportPreview(to file: URL) throws {
        let levels: [Int?] = [100, 50, 20, nil]
        let cell = NSSize(width: 84, height: 30)
        let size = NSSize(width: cell.width * CGFloat(levels.count), height: cell.height * 2)

        try writePNG(size: size, scale: 4, to: file) { _ in
            for (row, isDark) in [true, false].enumerated() {
                let background = NSRect(x: 0, y: CGFloat(row) * cell.height, width: size.width, height: cell.height)
                (isDark ? NSColor(white: 0.15, alpha: 1) : NSColor(white: 0.95, alpha: 1)).setFill()
                background.fill()
                for (column, level) in levels.enumerated() {
                    let status = BatteryStatus(headset: level.map { Headset(name: "", percentage: $0) })
                    drawStatus(
                        status, foreground: isDark ? .white : .black,
                        in: NSRect(origin: NSPoint(x: CGFloat(column) * cell.width, y: background.minY), size: cell)
                    )
                }
            }
        }
    }

    private static func drawStatus(_ status: BatteryStatus, foreground: NSColor, in cell: NSRect) {
        let image = HeadphonesIcon.menuBarImage(isConnected: status != .disconnected, isLow: status.isLow)
        let title = NSMutableAttributedString(attributedString: StatusTitle.make(for: status))
        if !status.isLow {
            title.addAttribute(.foregroundColor, value: foreground, range: NSRange(location: 0, length: title.length))
        }
        let gap: CGFloat = title.length == 0 ? 0 : 4
        let x = cell.midX - (image.size.width + gap + title.size().width) / 2
        let target = NSRect(
            x: x, y: cell.midY - image.size.height / 2, width: image.size.width, height: image.size.height
        )
        // Mimics how macOS tints template images.
        let tinted = NSImage(size: image.size, flipped: false) { rect in
            image.draw(in: rect)
            if image.isTemplate {
                foreground.set()
                rect.fill(using: .sourceAtop)
            }
            return true
        }
        tinted.draw(in: target)
        title.draw(at: NSPoint(x: target.maxX + gap, y: cell.midY - title.size().height / 2))
    }

    private static func drawAppIcon(in rect: NSRect) {
        let tile = rect.insetBy(dx: rect.width * 0.1, dy: rect.height * 0.1)
        let shape = NSBezierPath(roundedRect: tile, xRadius: tile.width * 0.225, yRadius: tile.width * 0.225)
        NSGradient(
            starting: NSColor(srgbRed: 0.20, green: 0.52, blue: 0.96, alpha: 1),
            ending: NSColor(srgbRed: 0.08, green: 0.26, blue: 0.66, alpha: 1)
        )?.draw(in: shape, angle: -90)
        drawHeadphones(in: tile.insetBy(dx: tile.width * 0.2, dy: tile.height * 0.2))
    }

    /// Plain headphones for the app icon. Apple's licence does not allow its
    /// symbols in app icons, so this one is drawn here.
    private static func drawHeadphones(in rect: NSRect) {
        let unit = rect.width / 100
        func point(_ x: CGFloat, _ y: CGFloat) -> NSPoint {
            NSPoint(x: rect.minX + x * unit, y: rect.minY + y * unit)
        }
        NSColor.white.set()

        let band = NSBezierPath()
        band.move(to: point(10, 30))
        band.line(to: point(10, 50))
        band.appendArc(withCenter: point(50, 50), radius: 40 * unit, startAngle: 180, endAngle: 0, clockwise: true)
        band.line(to: point(90, 30))
        band.lineWidth = 9 * unit
        band.stroke()

        for x in [5.5, 72.5] as [CGFloat] {
            let cup = NSRect(origin: point(x, 8), size: NSSize(width: 22 * unit, height: 38 * unit))
            NSBezierPath(roundedRect: cup, xRadius: 8 * unit, yRadius: 8 * unit).fill()
        }
    }

    private static func writePNG(
        size: NSSize, scale: CGFloat = 1, to file: URL, draw: (NSRect) -> Void
    ) throws {
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else { throw CocoaError(.fileWriteUnknown) }
        bitmap.size = size

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        draw(NSRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()

        guard let data = bitmap.representation(using: .png, properties: [:]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        try data.write(to: file)
    }
}
