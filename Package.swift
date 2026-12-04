// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Kotoba",
    platforms: [.macOS("14.4")],
    targets: [
        .executableTarget(name: "Kotoba", path: "Sources/Kotoba"),
        .executableTarget(name: "KotobaIcon", path: "Sources/KotobaIcon"),
        .testTarget(name: "KotobaTests", dependencies: ["Kotoba"], path: "Tests/KotobaTests"),
    ],
    swiftLanguageModes: [.v5]
)
