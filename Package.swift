// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "jtdict",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "CLineEdit", linkerSettings: [.linkedLibrary("edit")]),
        .target(name: "DictCore"),
        .executableTarget(name: "jtdict", dependencies: ["DictCore", "CLineEdit"]),
        .testTarget(name: "DictCoreTests", dependencies: ["DictCore"]),
    ]
)
