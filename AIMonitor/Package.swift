// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AIMonitor",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift.git", from: "6.24.0"),
    ],
    targets: [
        .executableTarget(
            name: "AIMonitor",
            dependencies: [
                .product(name: "GRDB", package: "GRDB.swift"),
            ],
            path: "src"
        ),
        .testTarget(
            name: "AIMonitorTests",
            dependencies: [
                "AIMonitor",
                .product(name: "GRDB", package: "GRDB.swift"),
            ],
            path: "Tests"
        ),
    ]
)
