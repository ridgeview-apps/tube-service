// swift-tools-version:6.2

import PackageDescription

let package = Package(
    name: "DataStores",
    platforms: [
        .iOS(.v18)
    ],
    products: [
        .library(name: "DataStores", targets: ["DataStores"])
    ],
    dependencies: [
        .package(path: "Shared"),
        .package(path: "Models")
    ],
    targets: [
        .target(
            name: "DataStores",
            dependencies: [
                "Shared",
                .product(name: "Models", package: "Models"),
                .product(name: "ModelStubs", package: "Models")
            ]
        ),
        .testTarget(
            name: "DataStoresTests",
            dependencies: ["DataStores"]
        )
    ]
)
