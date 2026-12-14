// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "URITests",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "t_uri",
            targets: [
                "URITests",
            ]
        ),
    ],
    dependencies: [
        .package(path: ".."),
        .package(
            url: "https://github.com/swift-tooling/TestFlows.git",
            branch: "master"
        ),
    ],
    targets: [
        .executableTarget(
            name: "URITests",
            dependencies: [
                .product(
                    name: "URI",
                    package: "URI"
                ),
                .product(
                    name: "TestFlows",
                    package: "TestFlows"
                ),
            ]
        ),
    ],
    swiftLanguageModes: [
        .v6,
    ]
)
