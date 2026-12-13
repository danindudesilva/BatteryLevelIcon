import AppKit
import BatteryCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let reader = AccessoryBatteryReader()
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let summaryItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Open at Login", action: #selector(toggleLoginItem), keyEquivalent: "")
    private let alertMenu = NSMenu()
    private var monitor: AccessoryBatteryMonitor?
    private var shownStatus: BatteryStatus?
    private var lowBatteryAlert = LowBatteryAlert(threshold: LowBatteryNotifier.threshold)

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem.button?.imagePosition = .imageLeading
        statusItem.menu = makeMenu()
        if lowBatteryAlert.threshold != nil { LowBatteryNotifier.requestPermission() }
        refresh()

        monitor = AccessoryBatteryMonitor { [weak self] in
            MainActor.assumeIsolated { self?.refresh() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(refresh), name: NSWorkspace.didWakeNotification, object: nil
        )
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        refresh()
        loginItem.state = LoginItem.isEnabled ? .on : .off
        for item in alertMenu.items {
            item.state = item.representedObject as? Int == lowBatteryAlert.threshold ? .on : .off
        }
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        summaryItem.isEnabled = false
        loginItem.target = self
        let about = NSMenuItem(title: "About BatteryLevelIcon", action: #selector(showAbout), keyEquivalent: "")
        about.target = self

        let alertItem = NSMenuItem(title: "Low Battery Alert", action: nil, keyEquivalent: "")
        alertItem.submenu = makeAlertMenu()

        menu.items = [
            summaryItem,
            .separator(),
            alertItem,
            loginItem,
            about,
            .separator(),
            NSMenuItem(title: "Quit BatteryLevelIcon", action: #selector(NSApplication.terminate), keyEquivalent: "q"),
        ]
        return menu
    }

    private func makeAlertMenu() -> NSMenu {
        let choices: [Int?] = [nil] + LowBatteryAlert.thresholdChoices
        alertMenu.items = choices.map { threshold in
            let title = threshold.map { "At \($0)%" } ?? "Off"
            let item = NSMenuItem(title: title, action: #selector(setAlertThreshold), keyEquivalent: "")
            item.target = self
            item.representedObject = threshold
            return item
        }
        return alertMenu
    }

    @objc private func setAlertThreshold(_ sender: NSMenuItem) {
        let threshold = sender.representedObject as? Int
        if lowBatteryAlert.threshold == nil, threshold != nil { LowBatteryNotifier.requestPermission() }
        LowBatteryNotifier.threshold = threshold
        lowBatteryAlert.threshold = threshold
        if let headset = lowBatteryAlert.update(with: reader.readStatus()) {
            LowBatteryNotifier.notify(headset)
        }
    }

    @objc private func refresh() {
        let status = reader.readStatus()
        guard status != shownStatus, let button = statusItem.button else { return }
        shownStatus = status

        button.image = HeadphonesIcon.menuBarImage(isConnected: status != .disconnected, isLow: status.isLow)
        button.attributedTitle = StatusTitle.make(for: status)
        button.toolTip = status.summary
        button.setAccessibilityLabel(status.summary)
        summaryItem.title = status.summary

        if let headset = lowBatteryAlert.update(with: status) {
            LowBatteryNotifier.notify(headset)
        }
    }

    @objc private func toggleLoginItem() {
        do {
            try LoginItem.toggle()
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
    }

    @objc private func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(nil)
    }
}

enum StatusTitle {
    static func make(for status: BatteryStatus) -> NSAttributedString {
        let size = NSFont.menuBarFont(ofSize: 0).pointSize
        var attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: .regular)
        ]
        // Without an explicit colour, macOS picks one that suits the menu bar.
        if status.isLow { attributes[.foregroundColor] = NSColor.systemRed }
        return NSAttributedString(string: status.title, attributes: attributes)
    }
}
