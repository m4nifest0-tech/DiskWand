import AppKit

/// macOS non offre un'API per sapere se un'app ha Accesso completo al disco. Come suggerisce
/// Apple agli sviluppatori, si prova ad aprire qualche cartella che serve davvero all'app.
enum FullDiskAccess {
    enum Status: Equatable {
        case granted
        case missing
        /// Nessuna delle cartelle di prova esiste: non si può dire nulla.
        case unknown
    }

    /// Cestino e Safari, già usati dalle pulizie. Mail e Messaggi restano fuori: sono dati
    /// personali, che DiskWand non tocca finché l'utente non lo chiede.
    static let probePaths = [".Trash", "Library/Safari"]

    static func status(home: URL = FileManager.default.homeDirectoryForCurrentUser) -> Status {
        status(ofProbes: probePaths.map { canOpen(home.appendingPathComponent($0)) })
    }

    /// Basta una cartella negata: da macOS 27.3 l'accesso può valere solo per alcune.
    static func status(ofProbes probes: [Bool?]) -> Status {
        let known = probes.compactMap { $0 }
        if known.isEmpty { return .unknown }
        return known.allSatisfy { $0 } ? .granted : .missing
    }

    /// Apre la cartella senza leggerne il contenuto. `nil` se non esiste.
    static func canOpen(_ folder: URL) -> Bool? {
        guard let handle = opendir(folder.path) else {
            return errno == EPERM || errno == EACCES ? false : nil
        }
        closedir(handle)
        return true
    }

    /// Da macOS 27.3 le app non compaiono più da sole nell'elenco: vanno aggiunte con "+" e
    /// macOS propone prima l'accesso a singole cartelle.
    static func requiresManualAdd(_ version: OperatingSystemVersion = ProcessInfo.processInfo.operatingSystemVersion) -> Bool {
        (version.majorVersion, version.minorVersion) >= (27, 3)
    }
}

/// Pannelli di Impostazioni di Sistema → Privacy e Sicurezza.
enum PrivacySettingsPane: String {
    /// Su macOS 27.3 questo indirizzo si ferma a Privacy e Sicurezza, da cui si raggiunge
    /// Accesso completo al disco: Apple lo considera un difetto e non ne indica un altro.
    case fullDiskAccess = "Privacy_AllFiles"
    case appManagement = "Privacy_AppBundles"

    var url: URL? {
        URL(string: "x-apple.systempreferences:com.apple.preference.security?\(rawValue)")
    }

    func open() {
        if let url { NSWorkspace.shared.open(url) }
    }
}

/// Stato di Accesso completo al disco condiviso dalle schermate. Va aggiornato quando l'app
/// torna in primo piano, cioè quando l'utente rientra da Impostazioni di Sistema.
@MainActor
final class PermissionCenter: ObservableObject {
    @Published private(set) var fullDiskAccess: FullDiskAccess.Status = .unknown
    /// Il permesso c'era e non c'è più: di solito dopo un aggiornamento dell'app.
    @Published private(set) var wasLost = false
    @Published private(set) var isReminderDismissed: Bool

    /// Promemoria in Panoramica, finché l'utente non lo chiude. Se poi il permesso viene
    /// concesso e perso, ricompare.
    var showsReminder: Bool { fullDiskAccess == .missing && !isReminderDismissed }

    private let defaults: UserDefaults
    private let probe: () -> FullDiskAccess.Status

    private enum Keys {
        static let wasGranted = "fullDiskAccessWasGranted"
        static let reminderDismissed = "fullDiskAccessReminderDismissed"
    }

    init(defaults: UserDefaults = .standard, probe: @escaping () -> FullDiskAccess.Status = { FullDiskAccess.status() }) {
        self.defaults = defaults
        self.probe = probe
        isReminderDismissed = defaults.bool(forKey: Keys.reminderDismissed)
        refresh()
    }

    func refresh() {
        let status = probe()
        if status == .granted {
            defaults.set(true, forKey: Keys.wasGranted)
            setReminderDismissed(false)
        }
        let lost = status == .missing && defaults.bool(forKey: Keys.wasGranted)
        // Assegna solo se cambia: ogni assegnazione ridisegna tutte le viste che osservano.
        if fullDiskAccess != status { fullDiskAccess = status }
        if wasLost != lost { wasLost = lost }
    }

    func dismissReminder() {
        setReminderDismissed(true)
    }

    private func setReminderDismissed(_ value: Bool) {
        guard isReminderDismissed != value else { return }
        isReminderDismissed = value
        defaults.set(value, forKey: Keys.reminderDismissed)
    }
}
