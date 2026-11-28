// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "swift-accessibility-ids",
    platforms: [.iOS(.v27), .macOS(.v27)],
    products: [
        .library(name: "AccessibilityIdentifiers", targets: ["AccessibilityIdentifiers"])
    ],
    dependencies: [
        // The identifiers AppUI's views take by default, which A11y takes its values from.
        .package(path: "../../../launchpad/Packages/swift-app-kit")
    ],
    targets: [
        .target(
            name: "AccessibilityIdentifiers",
            dependencies: [.product(name: "AppUIIdentifiers", package: "swift-app-kit")]
        ),
        .testTarget(
            name: "AccessibilityIdentifiersTests",
            dependencies: ["AccessibilityIdentifiers"]
        ),
    ]
)
