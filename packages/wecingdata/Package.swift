// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "wecingdata",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .watchOS(.v10)
    ],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "wecingdata",
            targets: ["wecingdata"]
        ),
    ],
    dependencies: [
        .package(path: "../wecingdomain")
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "wecingdata",
            dependencies: [
                .product(name: "wecingdomain", package: "wecingdomain")
            ],
            swiftSettings: [
                .enableUpcomingFeature("StrictConcurrency"),
            ],
        ),
        .testTarget(
            name: "wecingdataTests",
            dependencies: ["wecingdata", "wecingdomain"]
        ),
    ]
)
