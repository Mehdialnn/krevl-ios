// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Krevl",
    platforms: [
        .iOS(.v15)
    ],
    products: [
        .library(
            name: "Krevl",
            targets: ["Krevl"]
        ),
    ],
    targets: [
        .target(
            name: "Krevl",
            dependencies: [],
            path: "Sources/Krevl"
        ),
        .testTarget(
            name: "KrevlTests",
            dependencies: ["Krevl"],
            path: "Tests/KrevlTests"
        ),
    ]
)

