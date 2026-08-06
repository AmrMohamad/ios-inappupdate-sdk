// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "InAppUpdate",
    platforms: [
        .iOS(.v14)
    ],
    products: [
        .library(
            name: "InAppUpdate",
            targets: ["InAppUpdate"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "InAppUpdate"
        ),
        .testTarget(
            name: "InAppUpdateTests",
            dependencies: ["InAppUpdate"],
            resources: [
                .process("Fixtures")
            ]
        )
    ]
)
