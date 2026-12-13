import Foundation
import notify

/// Calls back on the main queue when an accessory connects, disconnects or
/// reports a new battery level. A slow timer covers any missed notification.
public final class AccessoryBatteryMonitor {
    private static let notificationNames = [
        "com.apple.system.accpowersources.source",
        "com.apple.system.accpowersources.attach",
        "com.apple.system.accpowersources.timeremaining",
    ]

    private var tokens: [Int32] = []
    private var timer: Timer?

    public init(refreshInterval: TimeInterval = 60, onChange: @escaping () -> Void) {
        for name in Self.notificationNames {
            var token: Int32 = 0
            let status = notify_register_dispatch(name, &token, .main) { _ in onChange() }
            if status == UInt32(NOTIFY_STATUS_OK) { tokens.append(token) }
        }

        let timer = Timer(timeInterval: refreshInterval, repeats: true) { _ in onChange() }
        timer.tolerance = refreshInterval / 6
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    deinit {
        tokens.forEach { notify_cancel($0) }
        timer?.invalidate()
    }
}
