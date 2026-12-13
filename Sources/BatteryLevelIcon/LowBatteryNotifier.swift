import BatteryCore
import Foundation
import UserNotifications

/// Shows the low battery notification and stores the alert threshold.
@MainActor
enum LowBatteryNotifier {
    private static let thresholdKey = "lowBatteryAlertThreshold"

    /// Alert at or below this percentage. Nil means alerts are off, stored as 0.
    static var threshold: Int? {
        get {
            guard UserDefaults.standard.object(forKey: thresholdKey) != nil else {
                return LowBatteryAlert.defaultThreshold
            }
            let value = UserDefaults.standard.integer(forKey: thresholdKey)
            return value > 0 ? value : nil
        }
        set { UserDefaults.standard.set(newValue ?? 0, forKey: thresholdKey) }
    }

    /// The notification centre needs an app bundle and crashes without one,
    /// for example under `swift run`.
    private static var center: UNUserNotificationCenter? {
        Bundle.main.bundleIdentifier == nil ? nil : .current()
    }

    private static let presenter = Presenter()

    static func requestPermission() {
        guard let center else { return }
        center.delegate = presenter
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func notify(_ headset: Headset) {
        guard let center else { return }
        center.delegate = presenter
        let content = UNMutableNotificationContent()
        content.title = "Headset battery low"
        content.body = "\(headset.name) is at \(headset.percentage)%."
        content.sound = .default
        center.add(UNNotificationRequest(identifier: "lowBattery", content: content, trigger: nil))
    }
}

/// Shows the banner even while the app is frontmost, such as when its menu is open.
private final class Presenter: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
