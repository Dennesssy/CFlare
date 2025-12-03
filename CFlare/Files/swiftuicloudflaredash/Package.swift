// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "CloudflareDashboard",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v16),
        .macOS(.v12),
        .tvOS(.v16),
        .watchOS(.v9)
    ],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "CloudflareDashboardCore",
            targets: ["CloudflareDashboardCore"]
        ),
        .library(
            name: "GristAPIKit",
            targets: ["GristAPIKit"]
        ),
        .executable(
            name: "CloudflareDashboard",
            targets: ["CloudflareDashboard"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-log.git", from: "1.5.0"),
        .package(url: "https://github.com/apple/swift-crypto.git", from: "3.0.0"),
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.3.0"),
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "CloudflareDashboardCore",
            dependencies: [
                .product(name: "Logging", package: "swift-log"),
                .product(name: "Crypto", package: "swift-crypto"),
            ],
            path: "Sources/Core"
        ),
        
        .target(
            name: "GristAPIKit",
            dependencies: [
                "CloudflareDashboardCore",
                .product(name: "Logging", package: "swift-log"),
            ],
            path: "Sources/GristAPIKit"
        ),

        .executableTarget(
            name: "CloudflareDashboard",
            dependencies: [
                "CloudflareDashboardCore",
                "GristAPIKit",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ],
            path: "Sources/App"
        ),
        
        .testTarget(
            name: "CloudflareDashboardTests",
            dependencies: [
                "CloudflareDashboardCore",
                "GristAPIKit",
            ],
            path: "Tests"
        )
    ],
    swiftLanguageVersions: [.v5]
)
