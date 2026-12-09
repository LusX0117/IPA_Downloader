// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "IPAMacApp",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "IPAMacApp",
            path: "Sources/IPAMacApp"
        )
    ]
)
