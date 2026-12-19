// swift-tools-version:6.2

import PackageDescription

let package = Package(
    name: "Models",
    platforms: [
        .iOS(.v18)
    ],
    products: [
        .library(name: "Models", targets: ["Models"]),
        .library(name: "ModelStubs", targets: ["ModelStubs"])
    ],
    dependencies: [
        .package(path: "Shared")
    ],
    targets: [
        .target(
            name: "Models",
            dependencies: ["Shared"],
            path: "Sources/Models",
            resources: [.process("Resources")],
            plugins: ["BuildBusStopDatabase"]
        ),
        .plugin(name: "BuildBusStopDatabase", capability: .buildTool()),
        .target(
            name: "ModelStubs",
            dependencies: [
                "Models"
            ],
            path: "Sources/ModelStubs",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "ModelsTests",
            dependencies: ["Models", "ModelStubs"]
        )
    ]
)
