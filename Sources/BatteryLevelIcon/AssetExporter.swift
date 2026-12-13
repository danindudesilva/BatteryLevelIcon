import AppKit
import BatteryCore

/// Renders the app icon and README preview from the same drawing code as the
/// menu bar icon. Used by the scripts in `scripts/`.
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
        HeadphonesIcon.draw(in: tile.insetBy(dx: tile.width * 0.17, dy: tile.height * 0.17), color: .white)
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
