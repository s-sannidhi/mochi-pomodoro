// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MochiPomodoro",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "MochiPomodoro",
            path: "Sources/MochiPomodoro",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
