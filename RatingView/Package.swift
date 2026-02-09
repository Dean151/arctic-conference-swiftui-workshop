// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "RatingView",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "RatingView", targets: ["RatingView"]),
    ],
    targets: [
        .target(name: "RatingView", swiftSettings: [.defaultIsolation(MainActor.self)]),
        .testTarget(name: "RatingViewPublicApi", dependencies: ["RatingView"], swiftSettings: [.defaultIsolation(MainActor.self)]),
    ],
    swiftLanguageModes: [.v6],
)
