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
        ),
        .executable(
            name: "VAIXLNSControlCenter",
            targets: ["VAIXLNSControlCenter"]
        )
    ],
    targets: [
        .target(
            name: "VAIXLNSApplePilot",
            dependencies: []
        ),
        .executableTarget(
            name: "VAIXLNSControlCenter",
            dependencies: ["VAIXLNSApplePilot"],
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "VAIXLNSApplePilotTests",
            dependencies: ["VAIXLNSApplePilot"]
        )
    ]
)
