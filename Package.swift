// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "StudyFlow",
    platforms: [.macOS(.v14)],
    targets: [
        .binaryTarget(
            name: "StudyFlowCoreC",
            path: "Libs/StudyFlowCore.xcframework"
        ),
        .executableTarget(
            name: "StudyFlow",
            dependencies: ["StudyFlowCoreC"],
            path: "Sources/StudyFlow",
            resources: []
        ),
        .testTarget(
            name: "StudyFlowTests",
            dependencies: ["StudyFlow"],
            path: "Tests/StudyFlowTests"
        )
    ]
)
