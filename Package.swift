// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "BlueMate",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "BlueMate",
            path: "Sources/BlueMate"
        ),
        .testTarget(name: "BlueMateTests", dependencies: ["BlueMate"])
    ]
)
