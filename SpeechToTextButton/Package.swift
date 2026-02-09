// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "SpeechToTextButton",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "SpeechToTextButton", targets: ["SpeechToTextButton"]),
    ],
    targets: [
        .target(name: "SpeechToTextButton", swiftSettings: [.defaultIsolation(MainActor.self)]),
    ],
    swiftLanguageModes: [.v6],
)
