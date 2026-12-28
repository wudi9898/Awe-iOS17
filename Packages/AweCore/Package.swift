// swift-tools-version: 6.2
// SPDX-License-Identifier: GPL-3.0-only
import PackageDescription

let package = Package(
    name: "AweCore",
    defaultLocalization: "zh-Hans",
    platforms: [.iOS(.v16)],
    products: [.library(name: "AweCore", targets: ["AweCore"])],
    dependencies: [.package(url: "https://github.com/pointfreeco/swift-perception.git", exact: "2.0.10")],
    targets: [
        .target(name: "AweCore", dependencies: [.product(name: "Perception", package: "swift-perception")], resources: [.process("Resources")], swiftSettings: [.swiftLanguageMode(.v5)]),
        .testTarget(name: "AweCoreTests", dependencies: ["AweCore"], swiftSettings: [.swiftLanguageMode(.v5)]),
    ]
)
