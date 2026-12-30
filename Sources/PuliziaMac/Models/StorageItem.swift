import Foundation

/// Gruppi della sezione "Spazio Nascosto": dati voluminosi che le altre sezioni non
/// coprono. Sono separati da `CleanableCategory` di proposito: Pulizia Automatica
/// preseleziona tutte le categorie della cache, e questi non vanno mai preselezionati.
enum StorageGroup: String, CaseIterable, Identifiable {
    case iosBackups
    case deviceSupport
    case simulators
    case developerCaches
    case containers
    case messaging

    var id: String { rawValue }

    /// Chiavi nel dizionario di localizzazione: vedi `Localization.swift`.
    var titleKey: String { "storage.group.\(rawValue)" }
    var noteKey: String { "storage.note.\(rawValue)" }

    /// Dati personali: analizzati solo se l'utente lo ha attivato esplicitamente.
    var isPersonal: Bool { self == .iosBackups || self == .messaging }
}

struct StorageItem: Identifiable, Hashable {
    enum Action: Hashable {
        case moveToTrash
        /// `simctl delete`: è una cancellazione permanente, non passa dal Cestino.
        case deleteSimulator(udid: String)
        /// Solo segnalazione: PuliziaMac mostra lo spazio ma non tocca i file.
        case reportOnly
    }

    var id: URL { path }
    let title: String
    let detail: String?
    let path: URL
    let group: StorageGroup
    let sizeBytes: Int64
    let action: Action

    var isActionable: Bool { action != .reportOnly }

    var isPermanentDeletion: Bool {
        if case .deleteSimulator = action { return true }
        return false
    }
}
