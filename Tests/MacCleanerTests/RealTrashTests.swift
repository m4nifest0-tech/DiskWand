import Foundation
import Testing
@testable import MacCleaner

/// Tutte le prove che usano il Cestino vero dell'utente stanno in questa suite, che le esegue
/// una alla volta: in parallelo, lo svuotamento eliminerebbe i file appena cestinati dalle altre.
@Suite(.serialized)
struct RealTrashTests {
    /// Andata e ritorno: il file torna dov'era, nel Cestino non resta nulla.
    @Test func roundTripThroughTheRealTrash() async throws {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }
        let suite = "RealTrashTests-\(UUID().uuidString)"
        let ledger = TrashLedger(defaults: try #require(UserDefaults(suiteName: suite)))
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let file = folder.appendingPathComponent("MacCleaner-test-\(UUID().uuidString).txt")
        try Data("originale".utf8).write(to: file)

        #expect(TrashService.moveToTrash([file], ledger: ledger).isEmpty)
        #expect(!fm.fileExists(atPath: file.path))
        let scan = await RestoreService.scan(ledger: ledger)
        // Senza Accesso completo al disco il Cestino può non essere leggibile: non è un errore.
        guard scan.unreadable.isEmpty else { return }
        let outcome = await RestoreService.restore(scan.items, ledger: ledger, elevate: { _ in
            Issue.record("Non servono privilegi di amministratore")
            return ElevatedShell.Result(success: false, errorMessage: nil)
        })

        #expect(outcome.restored.count == 1)
        #expect(try String(contentsOf: file, encoding: .utf8) == "originale")
    }

    /// Svuota il Cestino in modo DEFINITIVO, quindi gira solo sulle macchine usa e getta di
    /// GitHub Actions, mai con `swift test` su un Mac personale.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["GITHUB_ACTIONS"] == "true"))
    func cleaningKeepsMovedItemsRecoverableAndCountsThemOnce() throws {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        let trash = home.appendingPathComponent(".Trash")
        let folder = home.appendingPathComponent("MacCleaner-prova-\(UUID().uuidString)")
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }
        let suite = "RealTrashTests-\(UUID().uuidString)"
        let ledger = TrashLedger(defaults: try #require(UserDefaults(suiteName: suite)))
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }

        func makeFile(_ name: String, bytes: Int) throws -> URL {
            let url = folder.appendingPathComponent(name)
            try Data(repeating: 7, count: bytes).write(to: url)
            return url
        }

        // Cestinato dall'utente (fuori da MacCleaner) e cestinato da MacCleaner.
        let fromFinder = try makeFile("da-finder.bin", bytes: 200_000)
        let fromApp = try makeFile("da-app.bin", bytes: 100_000)
        try fm.trashItem(at: fromFinder, resultingItemURL: nil)
        #expect(TrashService.moveToTrash([fromApp], ledger: ledger).isEmpty)
        let before = try fm.contentsOfDirectory(atPath: trash.path)
        #expect(before.contains("da-finder.bin"))
        #expect(before.contains("da-app.bin"))

        let cache = try makeFile("cache.bin", bytes: 300_000)
        let cleaned = TrashService.clean([
            CleanableItem(path: cache, category: .appCaches, sizeBytes: 300_000, isDirectory: false),
            CleanableItem(path: trash, category: .trash, sizeBytes: 1, isDirectory: true)
        ], ledger: ledger)

        #expect(cleaned.failures.isEmpty)
        #expect(!fm.fileExists(atPath: cache.path))
        let after = try fm.contentsOfDirectory(atPath: trash.path)
        #expect(!after.contains("da-finder.bin"))
        #expect(!after.contains("da-app.bin"))
        // La voce pulita insieme al Cestino deve restare recuperabile.
        #expect(after.contains("cache.bin"))
        #expect(cleaned.alreadyCountedBytes >= 100_000)
        #expect(cleaned.newlyFreedBytes >= 500_000)

        // Svuotando di nuovo, cache.bin era già contata.
        let emptied = TrashService.emptyTrash(at: trash, ledger: ledger)
        #expect(emptied.failures.isEmpty)
        #expect(emptied.alreadyCountedBytes >= 300_000)
        #expect(!fm.fileExists(atPath: trash.appendingPathComponent("cache.bin").path))
        #expect(fm.fileExists(atPath: trash.path))
    }
}
