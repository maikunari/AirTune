// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AirTune",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "AirTune", targets: ["AirTune"])
    ],
    targets: [
        .executableTarget(
            name: "AirTune",
            path: "Sources/AirTune"
        )
    ]
)
