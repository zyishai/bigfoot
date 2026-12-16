// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Bigfoot",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "BigfootCore"),
        .testTarget(name: "BigfootCoreTests", dependencies: ["BigfootCore"]),
    ]
)
