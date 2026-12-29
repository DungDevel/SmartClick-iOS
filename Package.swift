// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SmartClick",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "SmartClick",
            targets: ["SmartClick"]
        ),
        .library(
            name: "SmartClickCore",
            targets: ["SmartClickCore"]
        ),
    ],
    targets: [
        .target(
            name: "SmartClickCore"
        ),
        .testTarget(
            name: "SmartClickCoreTests",
            dependencies: ["SmartClickCore"]
        ),
        .target(
            name: "SmartClick",
            dependencies: ["SmartClickCore"],
            resources: [
                .process("Resources")
            ]
        ),
    ]
)
