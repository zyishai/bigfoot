// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Bigfoot",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "BigfootCore"),
        .executableTarget(name: "Bigfoot", dependencies: ["BigfootCore"]),
        .testTarget(name: "BigfootCoreTests", dependencies: ["BigfootCore"]),
    ]
)
