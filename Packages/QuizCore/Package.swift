// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "QuizCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "QuizCore", targets: ["QuizCore"])],
    targets: [
        .target(name: "QuizCore"),
        .testTarget(name: "QuizCoreTests", dependencies: ["QuizCore"]),
    ]
)
