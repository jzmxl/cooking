// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RecipeEngine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "RecipeEngine", targets: ["RecipeEngine"])],
    targets: [
        .target(name: "RecipeEngine"),
        .testTarget(name: "RecipeEngineTests", dependencies: ["RecipeEngine"]),
    ]
)
