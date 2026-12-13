import Foundation
import IOKit.ps

/// Reads the battery levels macOS already collects from Bluetooth accessories,
/// the same data `pmset -g accps` prints.
///
/// `IOPSCopyPowerSourcesByType` is exported by IOKit but is not in the public
/// headers, so it is looked up at run time. If it is ever removed, the reader
/// finds no headset rather than crashing.
public struct AccessoryBatteryReader {
    private typealias CopyPowerSourcesByType = @convention(c) (Int32) -> Unmanaged<CFTypeRef>?

    /// The value that selects accessories only.
    private static let accessoryType: Int32 = 4

    private static let copyPowerSourcesByType: CopyPowerSourcesByType? = {
        let path = "/System/Library/Frameworks/IOKit.framework/IOKit"
        guard let library = dlopen(path, RTLD_LAZY),
              let symbol = dlsym(library, "IOPSCopyPowerSourcesByType")
        else { return nil }
        return unsafeBitCast(symbol, to: CopyPowerSourcesByType.self)
    }()

    public init() {}

    public func readStatus() -> BatteryStatus {
        BatteryStatus(headset: Headset.select(from: accessoryPowerSources()))
    }

    private func accessoryPowerSources() -> [[String: Any]] {
        guard let info = Self.copyPowerSourcesByType?(Self.accessoryType)?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
        else { return [] }

        return sources.compactMap {
            IOPSGetPowerSourceDescription(info, $0)?.takeUnretainedValue() as? [String: Any]
        }
    }
}
