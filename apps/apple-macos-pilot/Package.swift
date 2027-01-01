// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "VAIXLNSApplePilot",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "VAIXLNSApplePilot",
            targets: ["VAIXLNSApplePilot"]
        )
    ],
    targets: [
        .target(
            name: "VAIXLNSApplePilot",
            dependencies: []
        ),
        .testTarget(
            name: "VAIXLNSApplePilotTests",
            dependencies: ["VAIXLNSApplePilot"]
        )
    ]
)
