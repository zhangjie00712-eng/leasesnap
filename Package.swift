// swift-tools-version: 5.8
import PackageDescription

let package = Package(
    name: "LeaseSnap",
    platforms: [
        .macOS(.v13),
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "LeaseKit",
            targets: ["LeaseKit"]
        )
    ],
    targets: [
        .target(
            name: "LeaseKit",
            path: "Sources/LeaseKit"
        ),
        .testTarget(
            name: "LeaseKitTests",
            dependencies: ["LeaseKit"],
            path: "Tests/LeaseKitTests"
        )
    ]
)
