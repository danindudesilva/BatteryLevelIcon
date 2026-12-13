import AppKit
import BatteryCore

@main
@MainActor
enum Main {
    // NSApplication does not retain its delegate.
    private static let delegate = AppDelegate()

    static func main() throws {
        let arguments = Array(CommandLine.arguments.dropFirst())

        switch arguments.first {
        case "--print":
            print(AccessoryBatteryReader().readStatus().summary)
        case "--export-app-icon" where arguments.count == 2:
            try AssetExporter.exportAppIcon(to: URL(fileURLWithPath: arguments[1]))
        case "--export-preview" where arguments.count == 2:
            try AssetExporter.exportPreview(to: URL(fileURLWithPath: arguments[1]))
        default:
            let app = NSApplication.shared
            app.delegate = delegate
            app.setActivationPolicy(.accessory)
            app.run()
        }
    }
}
