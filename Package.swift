// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MacScore",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "macscore", targets: ["macscore"])],
    targets: [
        .executableTarget(name: "macscore"),
        .testTarget(name: "MacScoreTests", dependencies: ["macscore"])
    ]
)
