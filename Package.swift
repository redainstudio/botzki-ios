// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Botzki",
    platforms: [
        .iOS(.v16),
        .macOS(.v13),
    ],
    products: [
        .library(
            name: "Botzki",
            targets: ["Botzki"]
        ),
    ],
    targets: [
        .target(
            name: "Botzki",
            path: "Sources/Botzki"
        ),
        .testTarget(
            name: "BotzkiTests",
            dependencies: ["Botzki"],
            path: "Tests/BotzkiTests"
        ),
    ]
)
