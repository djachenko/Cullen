// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Cullen",
    platforms: [
        .iOS(.v18),
    ],
    products: [
        .library(
            name: "CullenModule",
            targets: [
                "CullenModule",
            ]
        ),
    ],
    dependencies: [
        .package(
            url: "https://github.com/Swinject/Swinject.git",
            from: "2.10.0"
        ),
        .package(
            url: "https://github.com/Swinject/SwinjectAutoregistration.git",
            from: "2.9.1"
        ),
        .package(
            url: "https://github.com/djachenko/justkitten-swift",
            .upToNextMinor(from: "0.5.0")
        ),
        .package(
            url: "https://github.com/onevcat/Kingfisher.git",
            from: "8.8.0"
        ),
        .package(
            url: "https://github.com/hayek/PopGestureRecognizerSwiftUI",
            from: "2.0.0"
        ),
        .package(
            url: "https://github.com/apple/swift-collections.git",
            from: "1.1.0"
        ),
    ],
    targets: [
        .target(
            name: "CullenModule",
            dependencies: [
                .product(name: "Appa", package: "justkitten-swift"),
                "Swinject",
                "SwinjectAutoregistration",
                .product(name: "JustKitten", package: "justkitten-swift"),
                .product(name: "ParaMap", package: "justkitten-swift"),
                .product(
                    name: "JustKittenDI",
                    package: "justkitten-swift"
                ),
                "Kingfisher",
                "PopGestureRecognizerSwiftUI",
                .product(
                    name: "DequeModule",
                    package: "swift-collections"
                ),
            ],
            path: "CullenModule/Sources"
        ),
        .testTarget(
            name: "CullenModuleTests",
            dependencies: [
                "CullenModule",
                .product(name: "JustKitten", package: "justkitten-swift"),
            ],
            path: "CullenModule/Tests"
        ),
    ],
    swiftLanguageModes: [.v5]
)
