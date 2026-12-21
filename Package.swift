// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "PuzzleGameCore",
    products: [
        .library(
            name: "PuzzleGameCore",
            targets: ["PuzzleGameCore"]
        )
    ],
    targets: [
        .target(
            name: "PuzzleGameCore"
        ),
        .testTarget(
            name: "PuzzleGameCoreTests",
            dependencies: ["PuzzleGameCore"]
        )
    ]
)
