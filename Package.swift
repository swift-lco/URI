// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "URI",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "URI",
            targets: [
                "URI",
            ]
        ),
    ],
    dependencies: [
        .package(
            url: "https://github.com/swift-lco/Primitives.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/swift-lco/Errors.git",
            branch: "master"
        ),
    ],
    targets: [
        .target(
            name: "URI",
            dependencies: [
                .product(
                    name: "Primitives",
                    package: "Primitives"
                ),
                .product(
                    name: "Errors",
                    package: "Errors"
                ),
            ]
        ),
    ],
    swiftLanguageModes: [
        .v6,
    ]
)
