import Foundation

/// Un elemento spostato nel Cestino da MacCleaner.
struct TrashRecord: Hashable, Sendable {
    let trashedURL: URL
    let inode: UInt64
    /// Dove si trovava prima; `nil` per le voci registrate da versioni che non lo salvavano.
    let originalURL: URL?
    let trashedAt: Date
    /// Falso se lo spostamento non ha aumentato lo "spazio liberato" (es. hardlink, cloni
    /// APFS, elementi di avvio): in quel caso il ripristino non deve diminuirlo.
    let countedAsFreed: Bool

    init(trashedURL: URL, inode: UInt64, originalURL: URL? = nil, trashedAt: Date = Date(), countedAsFreed: Bool = true) {
        self.trashedURL = trashedURL
        self.inode = inode
        self.originalURL = originalURL
        self.trashedAt = trashedAt
        self.countedAsFreed = countedAsFreed
    }
}

/// Ricorda quali elementi del Cestino ha spostato MacCleaner, e da dove. Serve a due cose:
/// - il loro spazio è già stato contato come "liberato" allo spostamento e non va contato
///   di nuovo allo svuotamento;
/// - si possono riportare nella posizione originale (vedi `RestoreService`).
///
/// Un elemento è riconosciuto da nome nel Cestino *e* inode: se l'utente svuota dal Finder
/// e poi cestina un altro file con lo stesso nome, quest'ultimo non viene scambiato per il primo.
final class TrashLedger: @unchecked Sendable {
    static let shared = TrashLedger()

    private static let key = "trashLedgerCountedItems"
    private let defaults: UserDefaults
    private let lock = NSLock()

    private enum Field {
        static let inode = "inode"
        static let original = "original"
        static let date = "date"
        static let counted = "counted"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Inode dell'elemento (senza seguire i link simbolici), `nil` se non leggibile.
    static func inode(of url: URL) -> UInt64? {
        let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
        return (attributes?[.systemFileNumber] as? NSNumber)?.uint64Value
    }

    /// Registra elementi appena spostati nel Cestino. L'inode va letto *prima* dello
    /// spostamento: dopo, senza Accesso completo al disco, `~/.Trash` può non essere leggibile.
    func record(_ records: [TrashRecord]) {
        guard !records.isEmpty else { return }
        lock.lock()
        defer { lock.unlock() }
        var entries = load()
        for record in records {
            var fields: [String: Any] = [
                Field.inode: String(record.inode),
                Field.date: record.trashedAt,
                Field.counted: record.countedAsFreed
            ]
            if let original = record.originalURL { fields[Field.original] = Self.path(original) }
            entries[Self.path(record.trashedURL)] = fields
        }
        defaults.set(entries, forKey: Self.key)
    }

    func record(trashedURL: URL, inode: UInt64) {
        record([TrashRecord(trashedURL: trashedURL, inode: inode)])
    }

    /// Tutte le voci registrate, senza verificare che siano ancora nel Cestino.
    func records() -> [TrashRecord] {
        lock.lock()
        defer { lock.unlock() }
        return load().compactMap { path, value in
            guard let inode = Self.inode(in: value) else { return nil }
            let fields = value as? [String: Any]
            return TrashRecord(
                trashedURL: URL(fileURLWithPath: path),
                inode: inode,
                originalURL: (fields?[Field.original] as? String).map { URL(fileURLWithPath: $0) },
                trashedAt: fields?[Field.date] as? Date ?? .distantPast,
                countedAsFreed: fields?[Field.counted] as? Bool ?? true
            )
        }
    }

    func contains(_ url: URL) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard let value = load()[Self.path(url)], let inode = Self.inode(of: url) else { return false }
        return Self.inode(in: value) == inode
    }

    /// Dimentica voci che non sono più nel Cestino.
    func forget(_ records: [TrashRecord]) {
        guard !records.isEmpty else { return }
        lock.lock()
        defer { lock.unlock() }
        var entries = load()
        for record in records {
            let path = Self.path(record.trashedURL)
            // Lo stesso nome può essere stato riusato da un elemento cestinato nel frattempo.
            guard let value = entries[path], Self.inode(in: value) == record.inode else { continue }
            entries[path] = nil
        }
        defaults.set(entries, forKey: Self.key)
    }

    /// Dopo uno svuotamento restano utili solo le voci che non è stato possibile eliminare.
    func prune(trash: URL, keeping remaining: [URL]) {
        lock.lock()
        defer { lock.unlock() }
        let kept = Set(remaining.map(Self.path))
        let prefix = Self.path(trash) + "/"
        let entries = load().filter { !$0.key.hasPrefix(prefix) || kept.contains($0.key) }
        defaults.set(entries, forKey: Self.key)
    }

    private func load() -> [String: Any] {
        defaults.dictionary(forKey: Self.key) ?? [:]
    }

    /// Il valore è un dizionario di campi, o solo l'inode nel formato precedente.
    private static func inode(in value: Any) -> UInt64? {
        let text = value as? String ?? (value as? [String: Any])?[Field.inode] as? String
        return text.flatMap(UInt64.init)
    }

    /// Percorso senza `/` finale, che le URL di cartelle possono avere o no.
    private static func path(_ url: URL) -> String {
        url.standardizedFileURL.path
    }
}
