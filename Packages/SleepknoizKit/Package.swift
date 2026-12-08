// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SleepknoizKit",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "SleepknoizCore", targets: ["SleepknoizCore"]),
    ],
    targets: [
        .target(name: "SleepknoizCore"),
        .testTarget(name: "SleepknoizCoreTests", dependencies: ["SleepknoizCore"]),
    ]
)
