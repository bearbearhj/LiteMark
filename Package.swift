// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LiteMark",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "LiteMark", targets: ["LiteMark"])
    ],
    targets: [
        .executableTarget(
            name: "LiteMark",
            path: "Sources/LiteMark",
            exclude: [
                "Resources/AppIcon.icns"
            ],
            resources: [
                .process("Resources")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        )
    ]
)
