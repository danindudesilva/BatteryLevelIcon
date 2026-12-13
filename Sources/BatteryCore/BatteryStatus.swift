/// What the menu bar should show.
public enum BatteryStatus: Equatable, Sendable {
    case disconnected
    case connected(Headset)

    public static let lowThreshold = 20

    public init(headset: Headset?) {
        self = headset.map(BatteryStatus.connected) ?? .disconnected
    }

    public var isLow: Bool {
        guard case .connected(let headset) = self else { return false }
        return headset.percentage <= Self.lowThreshold
    }

    /// Text beside the icon. Empty when disconnected.
    public var title: String {
        guard case .connected(let headset) = self else { return "" }
        return "\(headset.percentage)%"
    }

    /// Text for the menu, tooltip and VoiceOver.
    public var summary: String {
        guard case .connected(let headset) = self else { return "No headset connected" }
        return "\(headset.name): \(headset.percentage)%"
    }
}
