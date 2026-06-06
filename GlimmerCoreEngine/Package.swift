// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GlimmerCoreEngine",
    platforms: [
        .iOS(.v17),
        .watchOS(.v10)
    ],
    products: [
        .library(
            name: "GlimmerCoreEngine",
            targets: ["GlimmerCoreEngine"]),
    ],
    dependencies: [
        .package(url: "https://github.com/AudioKit/AudioKit.git", from: "5.6.0"),
        .package(url: "https://github.com/malcommac/SwiftDate.git", from: "7.0.0"),
        .package(url: "https://github.com/yannickl/DynamicColor.git", from: "5.0.0"),
        .package(url: "https://github.com/google/generative-ai-swift", from: "0.4.0")
    ],
    targets: [
        .target(
            name: "GlimmerCoreEngine",
            dependencies: [
                .product(name: "AudioKit", package: "AudioKit", condition: .when(platforms: [.iOS])),
                .product(name: "GoogleGenerativeAI", package: "generative-ai-swift"),
                "SwiftDate",
                "DynamicColor"
            ]
        ),
        .testTarget(
            name: "GlimmerCoreEngineTests",
            dependencies: ["GlimmerCoreEngine"]),
    ]
)

