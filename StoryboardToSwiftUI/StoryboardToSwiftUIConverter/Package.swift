// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "StoryboardToSwiftUIConverter",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "StoryboardToSwiftUIConverter",
            path: "Sources"
        )
    ]
)
