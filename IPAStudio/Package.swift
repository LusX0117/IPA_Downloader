// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "IPAStudio",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "IPAStudio",
            path: "Sources/IPAStudio"
        )
    ]
)
