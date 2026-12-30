// swift-tools-version:5.9
import PackageDescription

// NOTA: questa macchina ha solo le Command Line Tools (niente Xcode.app), che non
// includono XCTest.framework né il modulo Testing del toolchain. Per poter eseguire
// `swift test` senza Xcode, dichiariamo swift-testing come dipendenza SPM (vendorizza
// le sue sorgenti invece di richiedere il framework di sistema).
let package = Package(
    name: "DiskWand",
    platforms: [
        .macOS(.v14)
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-testing.git", from: "0.12.0")
    ],
    targets: [
        .executableTarget(
            name: "DiskWand",
            path: "Sources/DiskWand",
            exclude: ["Resources"]
        ),
        .testTarget(
            name: "DiskWandTests",
            dependencies: [
                "DiskWand",
                .product(name: "Testing", package: "swift-testing")
            ],
            path: "Tests/DiskWandTests"
        )
    ]
)
