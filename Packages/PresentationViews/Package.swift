// swift-tools-version:6.2

import PackageDescription

let package = Package(
    name: "PresentationViews",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v18)
    ],
    products: [
        .library(name: "PresentationViews", targets: ["PresentationViews"])
    ],
    dependencies: [
        .package(path: "Shared"),
        .package(path: "Models")
    ],
    targets: [
        .target(
            name: "PresentationViews",
            dependencies: [
                "Shared",
                .product(name: "Models", package: "Models"),
                .product(name: "ModelStubs", package: "Models")
            ],
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "PresentationViewsTests",
            dependencies: ["PresentationViews"]
        )
    ]
)
