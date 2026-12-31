// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "menubar-weather",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "menubar-weather"),
        .testTarget(name: "menubar-weatherTests", dependencies: ["menubar-weather"]),
    ]
)
