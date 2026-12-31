import Foundation
import Testing
@testable import DiskWand

struct AppOwnerTests {
    private static let installed: Set<String> = [
        "com.apple.Safari", "com.google.Chrome", "com.microsoft.VSCode", "org.mozilla.firefox",
        "com.apple.dt.Xcode", "com.docker.docker", "com.acme"
    ]

    private func owner(contents: [String] = []) -> AppOwner {
        AppOwner(
            locate: { Self.installed.contains($0) ? URL(fileURLWithPath: "/Applications/\($0).app") : nil },
            appsByName: ["spotify": URL(fileURLWithPath: "/Applications/Spotify.app")],
            contents: { _ in contents }
        )
    }

    private func app(_ path: String, contents: [String] = []) -> String? {
        owner(contents: contents).app(for: URL(fileURLWithPath: "/Users/prova/\(path)"))?
            .deletingPathExtension().lastPathComponent
    }

    @Test(arguments: [
        ("Library/Caches/com.apple.Safari", "com.apple.Safari"),
        ("Library/Containers/com.apple.Safari/Data/Library/Caches", "com.apple.Safari"),
        ("Library/Caches/com.microsoft.VSCode.ShipIt", "com.microsoft.VSCode"),
        ("Library/Saved Application State/com.apple.Safari.savedState", "com.apple.Safari"),
        ("Library/Group Containers/ABCDE12345.com.docker.docker", "com.docker.docker"),
        ("Library/Containers/com.docker.docker/Data/vms", "com.docker.docker"),
        ("Library/Caches/Firefox", "org.mozilla.firefox"),
        ("Library/Caches/Spotify", "Spotify"),
        ("Library/Application Support/Google/Chrome/Default/History", "com.google.Chrome"),
        ("Library/Developer/Xcode/DerivedData", "com.apple.dt.Xcode")
    ])
    func findsTheApp(path: String, expected: String) {
        #expect(app(path) == expected)
    }

    @Test(arguments: [
        "Library/Caches/Homebrew",                 // non è un'app
        "Library/Caches/com.disinstallata.App",    // app non più presente
        "Library/Caches/com.microsoft.autoupdate", // stesso sviluppatore, altra app
        "Library/Caches/com.acme.altro",           // idem, anche se esiste "com.acme"
        "Library/Caches",
        "Downloads/Spotify.dmg",
        ".npm",
        ".Trash"
    ])
    func prefersNoAppToTheWrongOne(path: String) {
        #expect(app(path) == nil)
    }

    @Test func sharedGoogleFolderIsChromeOnlyWhenItIsAlone() {
        #expect(app("Library/Caches/Google", contents: [".DS_Store", "Chrome"]) == "com.google.Chrome")
        #expect(app("Library/Caches/Google", contents: ["Chrome", "AndroidStudio2026.1"]) == nil)
        #expect(app("Library/Caches/Google") == nil)
    }

    @Test func anAppIsItsOwnOwner() {
        #expect(app("Applications/Prova.app") == "Prova")
        #expect(app("Applications/Prova.app/Contents/Helper.app/Contents/dati.bin") == "Prova")
    }
}
