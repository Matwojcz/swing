// swift-tools-version: 5.10
import PackageDescription

// The code both apps share: models, database, search, episodes, tag vocabulary, import, export and mood colours.
// Views stay in each app. The llama.cpp tagger stays in the Mac app until the phone runs a model of its own.
let package = Package(
    name: "SwingCore",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "SwingCore", targets: ["SwingCore"]),
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift.git", from: "7.0.0"),
    ],
    targets: [
        .target(name: "SwingCore", dependencies: [.product(name: "GRDB", package: "GRDB.swift")]),
    ]
)
