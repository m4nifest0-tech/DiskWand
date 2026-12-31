import Foundation

/// Riporta nella posizione originale ciò che DiskWand ha spostato nel Cestino.
///
/// Non sovrascrive mai: se nella posizione originale nel frattempo è comparso altro (tipico
/// delle cache, che le app ricreano), l'elemento resta nel Cestino ed è l'utente a decidere
/// se ripristinarlo con un altro nome.
enum RestoreService {
    struct Item: Identifiable, Hashable, Sendable {
        let record: TrashRecord
        let originalURL: URL
        let sizeBytes: Int64
        /// Vero se la posizione originale è già occupata.
        let hasConflict: Bool

        var id: URL { record.trashedURL }
    }

    struct ScanResult: Sendable {
        var items: [Item] = []
        /// Voci registrate ma non verificabili, di solito perché manca Accesso completo al disco.
        var unreadable: [URL] = []
    }

    enum ConflictPolicy: Sendable {
        case skip
        /// Ripristina accanto all'elemento esistente, aggiungendo il suffisso al nome.
        case rename(suffix: String)
    }

    struct Outcome {
        var restored: [Item] = []
        var conflicts: [Item] = []
        var failures: [TrashService.Failure] = []
        /// Byte da togliere dallo "spazio liberato": sono tornati a occupare la posizione originale.
        var bytesNoLongerFreed: Int64 = 0
    }

    enum RestoreError: LocalizedError {
        case noLongerInTrash
        case elevationFailed(String?)

        var errorDescription: String? {
            switch self {
            case .noLongerInTrash:
                return Localization.string("restore.error_missing", language: AppLanguage.current)
            case .elevationFailed(let message):
                return message ?? Localization.string("svc.elevation_failed", language: AppLanguage.current)
            }
        }
    }

    enum Presence: Equatable {
        case present(inode: UInt64)
        case missing
        /// Esiste o no, ma non abbiamo il permesso di saperlo.
        case unreadable
    }

    static func presence(of url: URL) -> Presence {
        var info = stat()
        if lstat(url.path, &info) == 0 {
            return .present(inode: UInt64(truncatingIfNeeded: info.st_ino))
        }
        return errno == ENOENT || errno == ENOTDIR ? .missing : .unreadable
    }

    /// Una posizione non leggibile non è considerata occupata: sarà lo spostamento, che non
    /// sovrascrive mai, a segnalare l'errore vero.
    private static func isOccupied(_ url: URL) -> Bool {
        if case .present = presence(of: url) { return true }
        return false
    }

    // MARK: - Elenco

    /// Elementi ancora nel Cestino di cui si conosce la posizione originale, dal più recente.
    /// Dimentica le voci non più valide (Cestino svuotato o elemento ripristinato dal Finder).
    static func scan(ledger: TrashLedger = .shared) async -> ScanResult {
        var result = ScanResult()
        var stale: [TrashRecord] = []
        var available: [(record: TrashRecord, original: URL)] = []

        for record in ledger.records() {
            switch presence(of: record.trashedURL) {
            case .present(let inode) where inode == record.inode:
                if let original = record.originalURL { available.append((record, original)) }
            case .present:
                stale.append(record)
            case .missing:
                // Se manca anche la cartella del Cestino, è su un disco scollegato: la voce
                // tornerà valida quando verrà ricollegato.
                if presence(of: record.trashedURL.deletingLastPathComponent()) != .missing {
                    stale.append(record)
                }
            case .unreadable:
                if record.originalURL != nil { result.unreadable.append(record.trashedURL) }
            }
        }
        ledger.forget(stale)

        let items = try? await BoundedConcurrency.map(available) { record, original in
            Item(
                record: record,
                originalURL: original,
                sizeBytes: (try? FileSizeScanner.size(of: record.trashedURL)) ?? 0,
                hasConflict: isOccupied(original)
            )
        }
        result.items = (items ?? []).sorted {
            ($0.record.trashedAt, $1.originalURL.path) > ($1.record.trashedAt, $0.originalURL.path)
        }
        return result
    }

    // MARK: - Ripristino

    /// `elevate` è sostituibile solo per i test.
    static func restore(
        _ items: [Item],
        onConflict policy: ConflictPolicy = .skip,
        ledger: TrashLedger = .shared,
        elevate: ([String]) async -> ElevatedShell.Result = { await ElevatedShell.run($0, reason: .restore) }
    ) async -> Outcome {
        var outcome = Outcome()
        var needingElevation: [(item: Item, destination: URL, error: Error)] = []

        // Prima le cartelle esterne: ripristinando prima un file contenuto in una di esse, la
        // cartella verrebbe ricreata e risulterebbe poi in conflitto con quella nel Cestino.
        for item in items.sorted(by: { $0.originalURL.pathComponents.count < $1.originalURL.pathComponents.count }) {
            var destination = item.originalURL
            if isOccupied(destination) {
                guard case .rename(let suffix) = policy else {
                    outcome.conflicts.append(item)
                    continue
                }
                destination = freeURL(for: destination, suffix: suffix)
            }

            do {
                guard presence(of: item.record.trashedURL) == .present(inode: item.record.inode) else {
                    throw RestoreError.noLongerInTrash
                }
                let fm = FileManager.default
                try fm.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
                // Fallisce, senza sovrascrivere, se la destinazione compare proprio ora.
                try fm.moveItem(at: item.record.trashedURL, to: destination)
                outcome.restored.append(item)
            } catch {
                if UniversalAppThinner.isPermissionError(error),
                   canElevate(owner: owner(of: item.record.trashedURL), destination: destination) {
                    needingElevation.append((item, destination, error))
                } else {
                    outcome.failures.append(.init(path: item.originalURL, underlyingError: error))
                }
            }
        }

        if !needingElevation.isEmpty {
            let result = await elevate(needingElevation.map {
                elevatedMove(from: $0.item.record, to: $0.destination)
            })
            for (item, destination, error) in needingElevation {
                // Conta ciò che è davvero successo sul disco, non l'esito dello script.
                if presence(of: destination) == .present(inode: item.record.inode) {
                    outcome.restored.append(item)
                } else {
                    let reason: Error = result.success ? error : RestoreError.elevationFailed(result.errorMessage)
                    outcome.failures.append(.init(path: item.originalURL, underlyingError: reason))
                }
            }
        }

        outcome.bytesNoLongerFreed = outcome.restored
            .filter(\.record.countedAsFreed)
            .reduce(0) { $0 + $1.sizeBytes }
        ledger.forget(outcome.restored.map(\.record))
        return outcome
    }

    /// Primo nome libero accanto a `url`: "Foto (ripristinato).jpg", "Foto (ripristinato 2).jpg"…
    static func freeURL(for url: URL, suffix: String) -> URL {
        let folder = url.deletingLastPathComponent()
        let ext = url.pathExtension
        let stem = ext.isEmpty ? url.lastPathComponent : url.deletingPathExtension().lastPathComponent
        var attempt = 1
        while true {
            let label = attempt == 1 ? suffix : "\(suffix) \(attempt)"
            let name = "\(stem) (\(label))" + (ext.isEmpty ? "" : ".\(ext)")
            let candidate = folder.appendingPathComponent(name)
            if isOccupied(candidate) { attempt += 1 } else { return candidate }
        }
    }

    // MARK: - Privilegi di amministratore

    /// Il registro è nelle preferenze dell'utente, quindi qualunque suo processo può
    /// modificarlo: con privilegi di root si spostano solo elementi già di proprietà di root
    /// (app del Mac App Store, agenti di sistema) e solo dove DiskWand può averli presi.
    static func canElevate(owner: UInt32?, destination: URL) -> Bool {
        let path = destination.standardizedFileURL.path
        return owner == 0 && (path.hasPrefix("/Applications/") || path.hasPrefix("/Library/"))
    }

    private static func owner(of url: URL) -> UInt32? {
        var info = stat()
        return lstat(url.path, &info) == 0 ? UInt32(info.st_uid) : nil
    }

    /// Ricontrolla proprietario, inode e destinazione nello script: tra la verifica e la
    /// password dell'utente può passare molto tempo.
    static func elevatedMove(from record: TrashRecord, to destination: URL) -> String {
        let source = ElevatedShell.shellQuoted(record.trashedURL.path)
        let target = ElevatedShell.shellQuoted(destination.path)
        let folder = ElevatedShell.shellQuoted(destination.deletingLastPathComponent().path)
        return "if [ ! -e \(target) ] && [ ! -L \(target) ]"
            + " && [ \"$(/usr/bin/stat -f '%u %i' \(source))\" = '0 \(record.inode)' ];"
            + " then { /bin/mkdir -p \(folder) && /bin/mv -n \(source) \(target); } || true; fi"
    }
}
