// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Memoria",
    platforms: [.macOS(.v14)],
    targets: [.executableTarget(name: "Memoria", path: "Sources")]
)
