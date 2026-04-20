// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Nocturne",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "Nocturne",
            path: "Sources/Nocturne"
        ),
        .testTarget(
            name: "NocturneTests",
            dependencies: ["Nocturne"],
            path: "Tests/NocturneTests"
        )
    ]
)
