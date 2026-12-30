import Foundation

/// Propone quali copie selezionare in ogni gruppo di duplicati. È solo una proposta:
/// l'eliminazione resta un'azione separata, confermata dall'utente.
enum DuplicateSelection {
    enum Strategy: CaseIterable {
        case keepOldest
        case keepNewest
    }

    /// Percorsi da selezionare. In ogni gruppo ne resta sempre fuori almeno uno, insieme
    /// alle copie che non libererebbero spazio: quelle con altri hardlink e i cloni APFS
    /// della copia tenuta.
    static func proposal(for groups: [DuplicateGroup], strategy: Strategy) -> Set<URL> {
        var selection: Set<URL> = []
        for group in groups {
            guard let kept = fileToKeep(in: group, strategy: strategy) else { continue }
            for copies in Dictionary(grouping: group.files, by: \.storage).values
            where copies[0].storage != kept.storage && !copies.contains(where: \.hasOtherHardlinks) {
                selection.formUnion(copies.map(\.path))
            }
        }
        return selection
    }

    /// Gruppi di cui la selezione eliminerebbe ogni copia: possibile solo selezionando a mano.
    static func groupsLosingEveryCopy(_ groups: [DuplicateGroup], selection: Set<URL>) -> Int {
        groups.filter { group in group.files.allSatisfy { selection.contains($0.path) } }.count
    }

    static func fileToKeep(in group: DuplicateGroup, strategy: Strategy) -> DuplicateFile? {
        group.files.min { first, second in
            // Una copia senza data nota è l'ultima scelta con entrambe le strategie.
            switch (first.modificationDate, second.modificationDate) {
            case let (a?, b?) where a != b:
                return strategy == .keepOldest ? a < b : a > b
            case (_?, nil): return true
            case (nil, _?): return false
            default: return isMoreLikelyOriginal(first.path, than: second.path)
            }
        }
    }

    /// Le copie fatte dal Finder conservano la data dell'originale. A parità di data vince
    /// il percorso meno annidato, poi il nome più corto: "a.pdf" rispetto a "a copia.pdf".
    private static func isMoreLikelyOriginal(_ first: URL, than second: URL) -> Bool {
        let a = (first.pathComponents.count, first.lastPathComponent.count, first.path)
        let b = (second.pathComponents.count, second.lastPathComponent.count, second.path)
        return a < b
    }
}
