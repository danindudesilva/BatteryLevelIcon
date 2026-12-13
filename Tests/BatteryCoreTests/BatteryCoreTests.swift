import Testing
@testable import BatteryCore

private func source(
    _ name: String = "soundcore Q20i",
    current: Any = 50,
    max: Any = 100,
    category: String = "Headphone"
) -> [String: Any] {
    ["Name": name, "Current Capacity": current, "Max Capacity": max, "Accessory Category": category]
}

@Suite struct HeadsetTests {
    @Test func readsNameAndLevel() {
        #expect(Headset(powerSource: source()) == Headset(name: "soundcore Q20i", percentage: 50))
    }

    @Test func scalesToMaximumCapacity() {
        #expect(Headset(powerSource: source(current: 3, max: 8))?.percentage == 38)
    }

    @Test func clampsOutOfRangeLevels() {
        #expect(Headset(powerSource: source(current: 120))?.percentage == 100)
        #expect(Headset(powerSource: source(current: -5))?.percentage == 0)
    }

    @Test func ignoresOtherAccessories() {
        #expect(Headset(powerSource: source("Magic Mouse", category: "Mouse")) == nil)
    }

    @Test func rejectsMalformedEntries() {
        #expect(Headset(powerSource: [:]) == nil)
        #expect(Headset(powerSource: source(max: 0)) == nil)
        #expect(Headset(powerSource: source(current: "half")) == nil)
    }

    @Test func ignoresEntriesThatAreNotPresent() {
        var entry = source()
        entry["Is Present"] = false
        #expect(Headset(powerSource: entry) == nil)
    }

    @Test func fallsBackWhenNameIsMissing() {
        #expect(Headset(powerSource: source(""))?.name == "Headset")
    }

    @Test func selectsFirstHeadset() {
        let sources = [source("Mouse", category: "Mouse"), source("A", current: 80), source("B", current: 10)]
        #expect(Headset.select(from: sources) == Headset(name: "A", percentage: 80))
    }

    @Test func selectsLowestOfSeveralPartsWithTheSameName() {
        let sources = [source("Buds", current: 70), source("Buds", current: 60)]
        #expect(Headset.select(from: sources)?.percentage == 60)
    }

    @Test func selectsNothingWhenNoneConnected() {
        #expect(Headset.select(from: []) == nil)
    }
}

@Suite struct BatteryStatusTests {
    @Test func connected() {
        let status = BatteryStatus(headset: Headset(name: "Q20i", percentage: 100))
        #expect(status.title == "100%")
        #expect(status.summary == "Q20i: 100%")
        #expect(!status.isLow)
    }

    @Test func lowAtTwentyPercentAndBelow() {
        #expect(BatteryStatus(headset: Headset(name: "Q20i", percentage: 20)).isLow)
        #expect(!BatteryStatus(headset: Headset(name: "Q20i", percentage: 21)).isLow)
    }

    @Test func disconnected() {
        let status = BatteryStatus(headset: nil)
        #expect(status == .disconnected)
        #expect(status.title.isEmpty)
        #expect(!status.isLow)
    }
}

@Suite struct LowBatteryAlertTests {
    private func status(_ percentage: Int?) -> BatteryStatus {
        BatteryStatus(headset: percentage.map { Headset(name: "Q20i", percentage: $0) })
    }

    @Test func alertsAtThreshold() {
        var alert = LowBatteryAlert(threshold: 10)
        #expect(alert.update(with: status(10)) == Headset(name: "Q20i", percentage: 10))
    }

    @Test func staysQuietAboveThreshold() {
        var alert = LowBatteryAlert(threshold: 10)
        #expect(alert.update(with: status(11)) == nil)
    }

    @Test func alertsOnceWhileLow() {
        var alert = LowBatteryAlert(threshold: 10)
        #expect(alert.update(with: status(10)) != nil)
        #expect(alert.update(with: status(5)) == nil)
        #expect(alert.update(with: status(0)) == nil)
    }

    @Test func alertsAgainAfterCharging() {
        var alert = LowBatteryAlert(threshold: 10)
        #expect(alert.update(with: status(10)) != nil)
        #expect(alert.update(with: status(50)) == nil)
        #expect(alert.update(with: status(10)) != nil)
    }

    @Test func alertsAgainAfterReconnecting() {
        var alert = LowBatteryAlert(threshold: 10)
        #expect(alert.update(with: status(10)) != nil)
        #expect(alert.update(with: status(nil)) == nil)
        #expect(alert.update(with: status(10)) != nil)
    }

    @Test func neverAlertsWhenOff() {
        var alert = LowBatteryAlert(threshold: nil)
        #expect(alert.update(with: status(0)) == nil)
    }

    @Test func changingThresholdRearms() {
        var alert = LowBatteryAlert(threshold: 10)
        #expect(alert.update(with: status(5)) != nil)
        alert.threshold = 5
        #expect(alert.update(with: status(5)) != nil)
    }
}
