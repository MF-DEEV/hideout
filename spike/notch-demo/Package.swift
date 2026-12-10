// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NotchDemo",
    platforms: [.macOS("26.0")],
    dependencies: [
        .package(url: "https://github.com/MrKai77/DynamicNotchKit.git", exact: "1.1.0")
    ],
    targets: [
        .executableTarget(name: "NotchDemo", dependencies: ["DynamicNotchKit"])
    ]
)
