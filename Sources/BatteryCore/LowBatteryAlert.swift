/// Decides when to warn that the headset battery is low: once when the level
/// reaches the threshold, then not again until the headset is charged above
/// the threshold or reconnected.
public struct LowBatteryAlert: Sendable {
    public static let defaultThreshold = 10
    public static let thresholdChoices = [5, 10, 15, 20]

    /// Alert at or below this percentage. Nil turns alerts off.
    public var threshold: Int? {
        didSet { if threshold != oldValue { hasAlerted = false } }
    }

    private var hasAlerted = false

    public init(threshold: Int? = defaultThreshold) {
        self.threshold = threshold
    }

    /// Records the latest status and returns the headset to warn about, if any.
    public mutating func update(with status: BatteryStatus) -> Headset? {
        guard let threshold, case .connected(let headset) = status else {
            hasAlerted = false
            return nil
        }
        guard headset.percentage <= threshold else {
            hasAlerted = false
            return nil
        }
        guard !hasAlerted else { return nil }
        hasAlerted = true
        return headset
    }
}
