/// A connected headset and its battery level.
public struct Headset: Equatable, Sendable {
    public let name: String
    /// Battery level from 0 to 100.
    public let percentage: Int

    public init(name: String, percentage: Int) {
        self.name = name
        self.percentage = min(max(percentage, 0), 100)
    }
}

extension Headset {
    /// Creates a headset from a macOS power source description.
    /// Returns nil if the entry is not a headset or has no usable battery level.
    public init?(powerSource: [String: Any]) {
        guard powerSource["Accessory Category"] as? String == "Headphone",
              powerSource["Is Present"] as? Bool ?? true,
              let current = powerSource["Current Capacity"] as? Int,
              let maximum = powerSource["Max Capacity"] as? Int,
              maximum > 0
        else { return nil }

        let name = powerSource["Name"] as? String ?? ""
        self.init(
            name: name.isEmpty ? "Headset" : name,
            percentage: Int((Double(current) / Double(maximum) * 100).rounded())
        )
    }

    /// Picks the headset to show: the first one listed. If macOS lists several
    /// entries with that name (left and right earbuds), the lowest level wins.
    public static func select(from powerSources: [[String: Any]]) -> Headset? {
        let headsets = powerSources.compactMap(Headset.init(powerSource:))
        guard let first = headsets.first else { return nil }
        return headsets
            .filter { $0.name == first.name }
            .min { $0.percentage < $1.percentage }
    }
}
