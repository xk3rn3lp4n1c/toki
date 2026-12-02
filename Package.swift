// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Toki",
    platforms: [
        .macOS(.v15)
    ],
    targets: [
        .executableTarget(
            name: "Toki",
            path: "Sources/Toki",
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        )
    ]
)
