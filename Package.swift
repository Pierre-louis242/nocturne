// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "OnDuty",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "OnDuty",
            path: "Sources/OnDuty"
        )
    ]
)
