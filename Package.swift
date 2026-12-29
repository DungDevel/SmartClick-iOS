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
            name: "SmartClickCore",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "SmartClickCoreTests",
            dependencies: ["SmartClickCore"]
        ),
        .target(
            name: "SmartClick",
            dependencies: ["SmartClickCore"]
        ),
    ]
)
