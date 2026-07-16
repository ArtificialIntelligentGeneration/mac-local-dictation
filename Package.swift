// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MacLocalDictation",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .executable(
            name: "MacLocalDictation",
            targets: ["MacLocalDictation"]
        )
    ],
    targets: [
        .executableTarget(
            name: "MacLocalDictation",
            path: "Sources/MacLocalDictation",
            resources: [
                .copy("Resources/BuddySprites")
            ]
        )
    ]
)
