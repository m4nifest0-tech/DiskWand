import Foundation

/// Simulazione di una pulizia: cosa verrebbe toccato e come, senza modificare nulla.
struct CleanupPreview: Identifiable {
    enum Action: String, Encodable {
        case moveToTrash = "move_to_trash"
        case deletePermanently = "delete_permanently"
    }

    struct Entry: Identifiable, Hashable {
        let path: URL
        let sizeBytes: Int64
        let action: Action
        /// Identificatore stabile, uguale in ogni lingua, per chi elabora il file esportato.
        let category: String

        var id: URL { path }
    }

    let id = UUID()
    let generatedAt: Date
    let entries: [Entry]
    let flushesDNS: Bool
    /// Spazio che si libererebbe, contando anche lo svuotamento del Cestino. Può essere
    /// inferiore alla somma delle voci: hardlink e cloni APFS condividono lo stesso spazio.
    let reclaimableBytes: Int64

    init(entries: [Entry], flushesDNS: Bool = false, reclaimableBytes: Int64? = nil, generatedAt: Date = Date()) {
        self.generatedAt = generatedAt
        self.entries = entries
        self.flushesDNS = flushesDNS
        self.reclaimableBytes = reclaimableBytes ?? entries.reduce(0) { $0 + $1.sizeBytes }
    }

    /// Simulazione per le sezioni che spostano soltanto nel Cestino.
    init(moving files: [(path: URL, sizeBytes: Int64)], category: String, reclaimableBytes: Int64? = nil) {
        self.init(
            entries: files.map { Entry(path: $0.path, sizeBytes: $0.sizeBytes, action: .moveToTrash, category: category) },
            reclaimableBytes: reclaimableBytes
        )
    }

    /// Simulazione di `TrashService.clean`. La voce "Cestino" viene espansa nel suo contenuto
    /// attuale, perché sono quegli elementi a essere eliminati definitivamente.
    static func make(for items: [CleanableItem], flushesDNS: Bool = false) async -> CleanupPreview {
        var entries: [Entry] = []
        for item in items {
            guard item.category == .trash else {
                entries.append(Entry(path: item.path, sizeBytes: item.sizeBytes, action: .moveToTrash, category: item.category.rawValue))
                continue
            }
            guard let contents = try? FileManager.default.contentsOfDirectory(at: item.path, includingPropertiesForKeys: nil, options: []) else {
                // Non leggibile: meglio la voce complessiva che un elenco vuoto.
                entries.append(Entry(path: item.path, sizeBytes: item.sizeBytes, action: .deletePermanently, category: item.category.rawValue))
                continue
            }
            let trashed = try? await BoundedConcurrency.map(contents) { path in
                Entry(
                    path: path,
                    sizeBytes: (try? FileSizeScanner.size(of: path)) ?? 0,
                    action: .deletePermanently,
                    category: CleanableCategory.trash.rawValue
                )
            }
            entries += (trashed ?? []).sorted { $0.sizeBytes > $1.sizeBytes }
        }
        return CleanupPreview(entries: entries, flushesDNS: flushesDNS)
    }

    func entries(for action: Action) -> [Entry] {
        entries.filter { $0.action == action }
    }

    // MARK: - Esportazione

    enum ExportFormat: String {
        case csv, json
    }

    func exported(as format: ExportFormat) throws -> Data {
        switch format {
        case .csv: return csv()
        case .json: return try json()
        }
    }

    private func csv() -> Data {
        var rows = ["action,category,bytes,path"]
        rows += entries.map { entry in
            "\(entry.action.rawValue),\(entry.category),\(entry.sizeBytes),\(Self.csvQuoted(entry.path.path))"
        }
        if flushesDNS { rows.append("flush_dns_cache,,,") }
        // Il BOM serve a Excel per riconoscere UTF-8 e mostrare bene gli accenti.
        return Data(("\u{FEFF}" + rows.joined(separator: "\r\n") + "\r\n").utf8)
    }

    /// Un nome di file può contenere virgole, virgolette e persino ritorni a capo.
    private static func csvQuoted(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    private struct Document: Encodable {
        struct Item: Encodable {
            let action: Action
            let category: String
            let bytes: Int64
            let path: String
        }

        let dryRun = true
        let generatedAt: Date
        let reclaimableBytes: Int64
        let flushesDNSCache: Bool
        let items: [Item]
    }

    private func json() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(Document(
            generatedAt: generatedAt,
            reclaimableBytes: reclaimableBytes,
            flushesDNSCache: flushesDNS,
            items: entries.map { .init(action: $0.action, category: $0.category, bytes: $0.sizeBytes, path: $0.path.path) }
        ))
    }
}
