import Foundation
import Testing
@testable import MacCleaner

struct BrowserPrivacyTests {
    private func makeHome() throws -> URL {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        for path in [
            "Library/Safari/History.db", "Library/Safari/History.db-wal", "Library/Safari/Bookmarks.plist",
            "Library/Containers/com.apple.Safari/Data/Library/Cookies/Cookies.binarycookies",
            "Library/Containers/com.apple.Safari/Data/Library/Safari/Profiles/ABCDEF01-0000/History.db",
            "Library/Application Support/Google/Chrome/Default/History",
            "Library/Application Support/Google/Chrome/Default/Login Data",
            "Library/Application Support/Google/Chrome/Default/Bookmarks",
            "Library/Application Support/Google/Chrome/Profile 1/Network/Cookies",
            "Library/Application Support/Google/Chrome/Profile 1/Network/Cookies-journal",
            "Library/Application Support/Google/Chrome/System Profile/History",
            "Library/Application Support/Firefox/Profiles/abc.default/places.sqlite",
            "Library/Application Support/Firefox/Profiles/abc.default/cookies.sqlite"
        ] { try home.createFile(path) }
        return home
    }

    @Test func findsOnlyHistoryAndCookies() throws {
        let home = try makeHome()
        defer { try? FileManager.default.removeItem(at: home) }
        let items = BrowserPrivacyScanner.scan(home: home).items

        let names = Set(items.flatMap { [$0.database] + $0.sidecars }.map(\.url.lastPathComponent))
        #expect(names == ["History.db", "History.db-wal", "Cookies.binarycookies", "History", "Cookies", "Cookies-journal", "cookies.sqlite"])
        #expect(items.count == 6)
        // `places.sqlite` contiene anche i segnalibri.
        #expect(!items.contains { $0.browserName == "Firefox" && $0.kind == .history })
    }

    @Test func respectsExcludedFolders() throws {
        let home = try makeHome()
        defer { try? FileManager.default.removeItem(at: home) }
        #expect(BrowserPrivacyScanner.scan(excludedFolders: [home], home: home).items.isEmpty)
    }

    private func item(_ browser: String) -> BrowserPrivacyItem {
        BrowserPrivacyItem(
            browserName: browser, bundleIdentifier: browser, profile: nil, kind: .history,
            database: .init(url: URL(fileURLWithPath: "/x/\(browser)"), sizeBytes: 10),
            sidecars: [.init(url: URL(fileURLWithPath: "/x/\(browser)-wal"), sizeBytes: 5)]
        )
    }

    @Test func neverMovesDataOfARunningBrowser() {
        var moved: [String] = []
        let result = BrowserPrivacyCleaner.clean(
            [item("aperto"), item("chiuso")],
            isRunning: { $0 == "aperto" },
            move: { moved += $0.map(\.lastPathComponent); return [] }
        )
        #expect(moved == ["chiuso", "chiuso-wal"])
        #expect(result.freedBytes == 15)
        #expect(result.failures.map(\.path.lastPathComponent) == ["aperto"])
    }

    @Test func keepsSidecarsWhenTheDatabaseCannotBeMoved() {
        var attempted: [String] = []
        let result = BrowserPrivacyCleaner.clean([item("db")], isRunning: { _ in false }, move: { paths in
            attempted += paths.map(\.lastPathComponent)
            return paths.map { .init(path: $0, underlyingError: CancellationError()) }
        })
        #expect(attempted == ["db"])
        #expect(result.freedBytes == 0)
    }
}
