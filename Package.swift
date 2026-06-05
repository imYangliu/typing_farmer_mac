// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "TypingFarmerMac",
    defaultLocalization: "zh-Hans",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "TypingFarmerMac", targets: ["TypingFarmerMac"]),
        .executable(name: "TypingFarmerCoreSelfTest", targets: ["TypingFarmerCoreSelfTest"]),
        .library(name: "TypingFarmerCore", targets: ["TypingFarmerCore"])
    ],
    targets: [
        .target(name: "TypingFarmerCore"),
        .executableTarget(
            name: "TypingFarmerCoreSelfTest",
            dependencies: ["TypingFarmerCore"]
        ),
        .executableTarget(
            name: "TypingFarmerMac",
            dependencies: ["TypingFarmerCore"],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "TypingFarmerCoreTests",
            dependencies: ["TypingFarmerCore"]
        )
    ],
    swiftLanguageModes: [.v5]
)
