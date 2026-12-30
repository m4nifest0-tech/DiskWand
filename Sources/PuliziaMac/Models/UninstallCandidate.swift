import Foundation

/// Quanto è certo che un residuo appartenga solo all'app da disinstallare. Solo `.exact`
/// viene preselezionato: tutto il resto lo sceglie l'utente.
enum LeftoverConfidence: String, CaseIterable {
    /// Nella Libreria dell'utente, con il nome o l'identificatore esatto dell'app.
    case exact
    /// Contenitore di gruppo: può essere condiviso con altre app dello stesso sviluppatore.
    case shared
    /// In /Library: riguarda tutti gli utenti del Mac e richiede la password.
    case system
    /// L'identificatore inizia come quello dell'app, ma potrebbe essere di un'altra.
    case possible
    /// Installato dallo stesso pacchetto .pkg dell'app.
    case receipt

    var isPreselected: Bool { self == .exact }
    /// Chiave nel dizionario di localizzazione; `nil` se non serve alcuna etichetta.
    var labelKey: String? { self == .exact ? nil : "uninstall.confidence.\(rawValue)" }
}

/// Un'app installata più gli eventuali file residui associati (preferenze, cache,
/// application support, log, ecc.) trovati per bundle identifier o nome.
struct LeftoverFile: Identifiable, Hashable {
    let id: URL
    let path: URL
    let sizeBytes: Int64
    let confidence: LeftoverConfidence

    init(path: URL, sizeBytes: Int64, confidence: LeftoverConfidence = .exact) {
        self.id = path
        self.path = path
        self.sizeBytes = sizeBytes
        self.confidence = confidence
    }
}

struct UninstallCandidate: Identifiable, Hashable {
    let id: URL
    let app: AppBundleInfo
    var leftovers: [LeftoverFile]
    /// Ricevute dei pacchetti .pkg che hanno installato l'app (vedi `PackageReceipts`).
    var receipts: [String]
    /// Vero se esiste un'altra copia installata dell'app: usa gli stessi residui.
    var hasOtherCopy: Bool

    init(app: AppBundleInfo, leftovers: [LeftoverFile] = [], receipts: [String] = [], hasOtherCopy: Bool = false) {
        self.id = app.id
        self.app = app
        self.leftovers = leftovers
        self.receipts = receipts
        self.hasOtherCopy = hasOtherCopy
    }

    var totalLeftoverSize: Int64 {
        leftovers.reduce(0) { $0 + $1.sizeBytes }
    }

    var preselectedLeftovers: Set<URL> {
        hasOtherCopy ? [] : Set(leftovers.filter(\.confidence.isPreselected).map(\.id))
    }
}
