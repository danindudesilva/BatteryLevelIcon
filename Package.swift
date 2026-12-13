// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BatteryLevelIcon",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "BatteryCore"),
        .executableTarget(name: "BatteryLevelIcon", dependencies: ["BatteryCore"]),
        .testTarget(name: "BatteryCoreTests", dependencies: ["BatteryCore"]),
    ]
)
