// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "dict",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "CLineEdit", linkerSettings: [.linkedLibrary("edit")]),
        .target(name: "DictCore"),
        .executableTarget(name: "dict", dependencies: ["DictCore", "CLineEdit"]),
        .testTarget(name: "DictCoreTests", dependencies: ["DictCore"]),
    ]
)
