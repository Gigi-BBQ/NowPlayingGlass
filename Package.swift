// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NowPlayingGlass",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "NowPlayingGlass",
            path: "Sources/NowPlayingGlass",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
