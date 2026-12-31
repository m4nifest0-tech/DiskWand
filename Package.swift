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
        .package(url: "https://github.com/apple/swift-testing.git", from: "0.12.0"),
        // Aggiornamento dell'app: versione fissa, verificata da SPM con la somma di controllo.
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.2")
    ],
    targets: [
        .executableTarget(
            name: "DiskWand",
            dependencies: [
                .product(name: "Sparkle", package: "Sparkle")
            ],
            path: "Sources/DiskWand",
            exclude: ["Resources"],
            // Dove si trova Sparkle.framework nel bundle creato da Scripts/build_app.sh.
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .testTarget(
            name: "DiskWandTests",
            dependencies: [
                "DiskWand",
                .product(name: "Sparkle", package: "Sparkle"),
                .product(name: "Testing", package: "swift-testing")
            ],
            path: "Tests/DiskWandTests"
        )
    ]
)
