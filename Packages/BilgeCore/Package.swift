// swift-tools-version: 5.9
import PackageDescription

// Oyunun arayüzden bağımsız çekirdeği: modeller, oyun kuralları, ilerleme ve içerik güncelleme.
let package = Package(
    name: "BilgeCore",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [.library(name: "BilgeCore", targets: ["BilgeCore"])],
    targets: [
        .target(name: "BilgeCore"),
        .testTarget(name: "BilgeCoreTests", dependencies: ["BilgeCore"])
    ]
)
