import Foundation
import Testing
@testable import PuliziaMac

struct RestoreServiceTests {
    private let fm = FileManager.default

    /// Cartella temporanea con un `.Trash` finto e un registro isolato.
    private final class Fixture {
        let root: URL
        let trash: URL
        let ledger: TrashLedger

        init() throws {
            root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            trash = root.appendingPathComponent(".Trash")
            ledger = TrashLedger(defaults: UserDefaults(suiteName: "RestoreServiceTests-\(UUID().uuidString)")!)
            try FileManager.default.createDirectory(at: trash, withIntermediateDirectories: true)
        }

        deinit { try? FileManager.default.removeItem(at: root) }

        /// Simula lo spostamento nel Cestino di un file che si trovava in `original`.
        @discardableResult
        func trashFile(_ name: String, from original: String, text: String = "cestinato", counted: Bool = true) throws -> TrashRecord {
            let url = trash.appendingPathComponent(name)
            try Data(text.utf8).write(to: url)
            return try record(url, from: original, counted: counted)
        }

        @discardableResult
        func record(_ url: URL, from original: String, counted: Bool = true) throws -> TrashRecord {
            let record = TrashRecord(
                trashedURL: url,
                inode: try #require(TrashLedger.inode(of: url)),
                originalURL: root.appendingPathComponent(original),
                countedAsFreed: counted
            )
            ledger.record([record])
            return record
        }

        func text(_ path: String) -> String? {
            try? String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
        }
    }

    private static let noElevation: ([String]) async -> ElevatedShell.Result = { _ in
        Issue.record("Non doveva chiedere privilegi di amministratore")
        return .init(success: false, errorMessage: nil)
    }

    @Test func restoresToOriginalLocationRecreatingFolders() async throws {
        let fixture = try Fixture()
        try fixture.trashFile("doc 10.22.36.txt", from: "Documenti/Lavoro/doc.txt")

        let items = await RestoreService.scan(ledger: fixture.ledger).items
        #expect(items.count == 1)
        #expect(items.first?.hasConflict == false)
        let outcome = await RestoreService.restore(items, ledger: fixture.ledger, elevate: Self.noElevation)

        #expect(outcome.restored == items)
        #expect(outcome.failures.isEmpty)
        #expect(outcome.bytesNoLongerFreed == items[0].sizeBytes)
        #expect(outcome.bytesNoLongerFreed > 0)
        #expect(fixture.text("Documenti/Lavoro/doc.txt") == "cestinato")
        #expect(try fm.contentsOfDirectory(atPath: fixture.trash.path).isEmpty)
        #expect(fixture.ledger.records().isEmpty)
    }

    @Test func neverOverwritesAnExistingItem() async throws {
        let fixture = try Fixture()
        try fixture.trashFile("cache.db", from: "cache.db")
        try Data("nuovo".utf8).write(to: fixture.root.appendingPathComponent("cache.db"))

        let items = await RestoreService.scan(ledger: fixture.ledger).items
        #expect(items.first?.hasConflict == true)
        let outcome = await RestoreService.restore(items, ledger: fixture.ledger, elevate: Self.noElevation)

        #expect(outcome.conflicts == items)
        #expect(outcome.restored.isEmpty)
        #expect(outcome.bytesNoLongerFreed == 0)
        #expect(fixture.text("cache.db") == "nuovo")
        #expect(fixture.text(".Trash/cache.db") == "cestinato")
        #expect(fixture.ledger.records().count == 1)
    }

    @Test func renamesOnRequestWithoutTouchingExistingItems() async throws {
        let fixture = try Fixture()
        try fixture.trashFile("foto.jpg", from: "foto.jpg")
        try Data("nuovo".utf8).write(to: fixture.root.appendingPathComponent("foto.jpg"))
        try Data("altro".utf8).write(to: fixture.root.appendingPathComponent("foto (ripristinato).jpg"))

        let items = await RestoreService.scan(ledger: fixture.ledger).items
        let outcome = await RestoreService.restore(
            items, onConflict: .rename(suffix: "ripristinato"), ledger: fixture.ledger, elevate: Self.noElevation
        )

        #expect(outcome.restored == items)
        #expect(fixture.text("foto.jpg") == "nuovo")
        #expect(fixture.text("foto (ripristinato).jpg") == "altro")
        #expect(fixture.text("foto (ripristinato 2).jpg") == "cestinato")
    }

    @Test func brokenSymlinkCountsAsAnExistingItem() async throws {
        let fixture = try Fixture()
        try fixture.trashFile("a.txt", from: "a.txt")
        try fm.createSymbolicLink(
            at: fixture.root.appendingPathComponent("a.txt"),
            withDestinationURL: fixture.root.appendingPathComponent("inesistente")
        )
        let items = await RestoreService.scan(ledger: fixture.ledger).items
        #expect(items.first?.hasConflict == true)
    }

    @Test func restoresFolderAndAFileThatWasInsideIt() async throws {
        let fixture = try Fixture()
        // Prima cestinato il file, poi la cartella che lo conteneva.
        try fixture.trashFile("dentro.txt", from: "Progetto/dentro.txt")
        let folder = fixture.trash.appendingPathComponent("Progetto")
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("resto".utf8).write(to: folder.appendingPathComponent("resto.txt"))
        try fixture.record(folder, from: "Progetto")

        let items = await RestoreService.scan(ledger: fixture.ledger).items
        let outcome = await RestoreService.restore(items, ledger: fixture.ledger, elevate: Self.noElevation)

        #expect(outcome.restored.count == 2)
        #expect(fixture.text("Progetto/dentro.txt") == "cestinato")
        #expect(fixture.text("Progetto/resto.txt") == "resto")
    }

    @Test func scanForgetsItemsNoLongerInTrash() async throws {
        let fixture = try Fixture()
        try fixture.trashFile("eliminato.txt", from: "eliminato.txt")
        try fm.removeItem(at: fixture.trash.appendingPathComponent("eliminato.txt"))
        // Stesso nome, ma è un altro file.
        let reused = fixture.trash.appendingPathComponent("riusato.txt")
        try Data("altro".utf8).write(to: reused)
        fixture.ledger.record([TrashRecord(
            trashedURL: reused,
            inode: try #require(TrashLedger.inode(of: reused)) + 1,
            originalURL: fixture.root.appendingPathComponent("riusato.txt")
        )])
        // Cestino di un disco scollegato: può tornare.
        fixture.ledger.record([TrashRecord(
            trashedURL: fixture.root.appendingPathComponent("Volume/.Trashes/501/x.txt"),
            inode: 7,
            originalURL: fixture.root.appendingPathComponent("Volume/x.txt")
        )])

        let result = await RestoreService.scan(ledger: fixture.ledger)

        #expect(result.items.isEmpty)
        #expect(fixture.ledger.records().map(\.inode) == [7])
    }

    @Test func doesNotRestoreAnItemReplacedAfterTheScan() async throws {
        let fixture = try Fixture()
        let record = try fixture.trashFile("a.txt", from: "a.txt")
        let items = await RestoreService.scan(ledger: fixture.ledger).items
        try Data("intruso".utf8).write(to: fixture.trash.appendingPathComponent("b.txt"))
        try fm.removeItem(at: record.trashedURL)
        try fm.moveItem(at: fixture.trash.appendingPathComponent("b.txt"), to: record.trashedURL)

        let outcome = await RestoreService.restore(items, ledger: fixture.ledger, elevate: Self.noElevation)

        #expect(outcome.restored.isEmpty)
        #expect(outcome.failures.count == 1)
        #expect(fixture.text("a.txt") == nil)
    }

    @Test func uncountedItemsDoNotReduceFreedSpace() async throws {
        let fixture = try Fixture()
        try fixture.trashFile("agente.plist", from: "agente.plist", counted: false)
        let items = await RestoreService.scan(ledger: fixture.ledger).items
        let outcome = await RestoreService.restore(items, ledger: fixture.ledger, elevate: Self.noElevation)
        #expect(outcome.restored.count == 1)
        #expect(outcome.bytesNoLongerFreed == 0)
    }

    @Test func ledgerReadsThePreviousFormat() throws {
        let suite = "RestoreServiceTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        let url = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try Data().write(to: url)
        defer { try? fm.removeItem(at: url) }
        let inode = try #require(TrashLedger.inode(of: url))
        defaults.set([url.standardizedFileURL.path: String(inode)], forKey: "trashLedgerCountedItems")

        let ledger = TrashLedger(defaults: defaults)

        #expect(ledger.contains(url))
        #expect(ledger.records().first?.inode == inode)
        #expect(ledger.records().first?.originalURL == nil)
    }

    @Test func elevationIsLimitedToRootOwnedItemsInKnownFolders() {
        let app = URL(fileURLWithPath: "/Applications/Foo.app")
        #expect(RestoreService.canElevate(owner: 0, destination: app))
        #expect(RestoreService.canElevate(owner: 0, destination: URL(fileURLWithPath: "/Library/LaunchAgents/a.plist")))
        #expect(!RestoreService.canElevate(owner: 501, destination: app))
        #expect(!RestoreService.canElevate(owner: nil, destination: app))
        #expect(!RestoreService.canElevate(owner: 0, destination: URL(fileURLWithPath: "/etc/sudoers.d/x")))
        #expect(!RestoreService.canElevate(owner: 0, destination: URL(fileURLWithPath: "/Applications/../etc/x")))
    }

    @Test func elevatedMoveQuotesPathsAndNeverOverwrites() {
        let record = TrashRecord(trashedURL: URL(fileURLWithPath: "/T/L'app $(id).app"), inode: 42)
        let line = RestoreService.elevatedMove(from: record, to: URL(fileURLWithPath: "/Applications/L'app.app"))
        #expect(line.contains("'/T/L'\\''app $(id).app'"))
        #expect(line.contains("[ ! -e '/Applications/L'\\''app.app' ]"))
        #expect(line.contains("'0 42'"))
        #expect(line.contains("mv -n"))
    }

    @Test func freeTrashURLAvoidsExistingAndAlreadyAssignedNames() throws {
        let fixture = try Fixture()
        let first = URL(fileURLWithPath: "/L/Caches/com.foo")
        let second = URL(fileURLWithPath: "/L/Containers/com.foo")

        let a = TrashService.freeTrashURL(for: first, in: fixture.trash)
        let b = TrashService.freeTrashURL(for: second, avoiding: [a], in: fixture.trash)
        #expect(a.lastPathComponent == "com.foo")
        #expect(b != a)

        try fixture.trashFile("Foo.app", from: "Foo.app")
        let c = TrashService.freeTrashURL(for: URL(fileURLWithPath: "/Applications/Foo.app"), in: fixture.trash)
        #expect(c.lastPathComponent != "Foo.app")
        #expect(c.pathExtension == "app")
    }

    /// Andata e ritorno con il Cestino vero: il file torna dov'era, nel Cestino non resta nulla.
    @Test func roundTripThroughTheRealTrash() async throws {
        let fixture = try Fixture()
        let file = fixture.root.appendingPathComponent("PuliziaMac-test-\(UUID().uuidString).txt")
        try Data("originale".utf8).write(to: file)

        #expect(TrashService.moveToTrash([file], ledger: fixture.ledger).isEmpty)
        #expect(!fm.fileExists(atPath: file.path))
        let scan = await RestoreService.scan(ledger: fixture.ledger)
        // Senza Accesso completo al disco il Cestino può non essere leggibile: non è un errore.
        guard scan.unreadable.isEmpty else { return }
        let outcome = await RestoreService.restore(scan.items, ledger: fixture.ledger, elevate: Self.noElevation)

        #expect(outcome.restored.count == 1)
        #expect(try String(contentsOf: file, encoding: .utf8) == "originale")
    }
}
