import Foundation
import Sparkle

enum AppUpdateFailure: Equatable {
    /// Rete assente, GitHub non raggiungibile o elenco delle versioni non valido.
    case check
    /// Sostituzione bloccata da macOS (Gestione app) o cartella non scrivibile.
    case permission
    /// App avviata dal disco immagine o da una copia temporanea in sola lettura.
    case location
    case cancelled
    /// Download, firma o installazione non riusciti: resta la versione in uso.
    case install
}

enum AppUpdateState: Equatable {
    case idle
    case checking
    case upToDate
    case available(String)
    /// Frazione scaricata (0...1), `nil` se la dimensione non è nota.
    case downloading(Double?)
    case preparing
    /// Già scaricata e verificata: si installa alla chiusura dell'app, o subito con `install()`.
    case ready(String)
    case failed(AppUpdateFailure)

    /// Versione che si può installare con un clic.
    var installableVersion: String? {
        switch self {
        case .available(let version), .ready(let version): return version
        default: return nil
        }
    }

    /// Da mostrare in Panoramica: nuova versione, avanzamento o installazione non riuscita.
    /// Un controllo fallito (es. senza rete) si vede solo in Aggiornamenti.
    var isNotice: Bool {
        if case .failed(let failure) = self { return failure != .check }
        return installableVersion != nil || isInstalling
    }

    var isInstalling: Bool {
        switch self {
        case .downloading, .preparing: return true
        default: return false
        }
    }
}

/// Aggiorna DiskWand dall'interno dell'app, tramite Sparkle.
///
/// Sparkle accetta solo un elenco di versioni e uno zip firmati con la chiave EdDSA di chi
/// pubblica le release (`SUPublicEDKey` nell'Info.plist): la firma del codice, senza un account
/// Apple, non proverebbe da dove arriva il file. Sostituisce poi l'app e la riavvia.
///
/// Questa classe fa anche da interfaccia di Sparkle (`SPUUserDriver`), così stato e pulsanti
/// restano nelle schermate di DiskWand invece che in finestre separate.
@MainActor
final class AppUpdater: NSObject, ObservableObject {
    /// Pagina da aprire a mano quando l'aggiornamento dall'app non è possibile.
    static let releasesPage = URL(string: "https://github.com/m4nifest0-tech/DiskWand/releases/latest")!

    @Published private(set) var state: AppUpdateState = .idle

    /// Le preferenze vere sono quelle di Sparkle: qui se ne tiene una copia per le view.
    @Published var checksAutomatically = true {
        didSet {
            guard checksAutomatically != oldValue else { return }
            updater?.automaticallyChecksForUpdates = checksAutomatically
        }
    }
    @Published var installsAutomatically = false {
        didSet {
            guard installsAutomatically != oldValue else { return }
            updater?.automaticallyDownloadsUpdates = installsAutomatically
        }
    }

    let currentVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String

    /// `false` fuori dal bundle (es. `swift run`) o se la build non contiene la chiave pubblica.
    var isSupported: Bool { updater != nil }

    private var updater: SPUUpdater?
    /// Prosegue con l'aggiornamento proposto. Da usare una volta sola.
    private var proceed: (() -> Void)?
    private var expectedBytes: UInt64 = 0
    private var receivedBytes: UInt64 = 0

    /// Preferenza delle versioni fino alla 1.8.0, che controllavano da sole la Release.
    private static let legacyChecksKey = "appUpdateAutomaticCheck"

    func start(defaults: UserDefaults = .standard) {
        guard updater == nil,
              Bundle.main.bundleURL.pathExtension == "app",
              Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") != nil else { return }

        let updater = SPUUpdater(hostBundle: .main, applicationBundle: .main, userDriver: self, delegate: self)
        if let legacy = defaults.object(forKey: Self.legacyChecksKey) as? Bool {
            updater.automaticallyChecksForUpdates = legacy
            defaults.removeObject(forKey: Self.legacyChecksKey)
        }
        do {
            try updater.start()
        } catch {
            NSLog("Aggiornamenti non disponibili: %@", error.localizedDescription)
            return
        }
        checksAutomatically = updater.automaticallyChecksForUpdates
        installsAutomatically = updater.automaticallyDownloadsUpdates
        self.updater = updater

        // A ogni avvio, poi una volta al giorno: una versione già trovata ma non installata
        // non viene ricordata da un avvio all'altro.
        if checksAutomatically { updater.checkForUpdatesInBackground() }
    }

    func check() {
        guard let updater, updater.canCheckForUpdates, proceed == nil else { return }
        updater.checkForUpdates()
    }

    /// Scarica (se serve), installa e riavvia l'app.
    func install() {
        guard let proceed else { return }
        self.proceed = nil
        state = .preparing
        proceed()
    }

    func fail(_ error: Error) {
        let code = (error as NSError).domain == SUSparkleErrorDomain ? (error as NSError).code : 0
        // Nessuna nuova versione, oppure autorizzazione rimandata: Sparkle la ripropone da sé.
        guard code != Int(SUError.noUpdateError.rawValue),
              code != Int(SUError.installationAuthorizeLaterError.rawValue) else { return }
        NSLog("Aggiornamento non riuscito: %@", String(describing: error))
        proceed = nil
        // Lo stesso errore può arrivare sia come interfaccia sia come delegate.
        if case .failed = state { return }
        state = .failed(Self.failure(code: code, whileInstalling: state.isInstalling))
    }

    nonisolated static func failure(code: Int, whileInstalling: Bool) -> AppUpdateFailure {
        switch code {
        case Int(SUError.installationWriteNoPermissionError.rawValue): return .permission
        case Int(SUError.runningFromDiskImageError.rawValue), Int(SUError.runningTranslocated.rawValue): return .location
        case Int(SUError.installationCanceledError.rawValue): return .cancelled
        default: return whileInstalling ? .install : .check
        }
    }

    nonisolated static func fraction(received: UInt64, expected: UInt64) -> Double? {
        expected > 0 ? min(1, Double(received) / Double(expected)) : nil
    }
}

// MARK: - Interfaccia di Sparkle

extension AppUpdater: SPUUserDriver {
    /// Mai mostrata: `SUEnableAutomaticChecks` è già nell'Info.plist.
    func show(_ request: SPUUpdatePermissionRequest, reply: @escaping (SUUpdatePermissionResponse) -> Void) {
        reply(SUUpdatePermissionResponse(automaticUpdateChecks: checksAutomatically, sendSystemProfile: false))
    }

    func showUserInitiatedUpdateCheck(cancellation: @escaping () -> Void) {
        state = .checking
    }

    func showUpdateFound(with appcastItem: SUAppcastItem, state: SPUUserUpdateState, reply: @escaping (SPUUserUpdateChoice) -> Void) {
        proceed = { reply(.install) }
        self.state = .available(appcastItem.displayVersionString)
    }

    // Le note di versione restano nella pagina della Release.
    func showUpdateReleaseNotes(with downloadData: SPUDownloadData) {}
    func showUpdateReleaseNotesFailedToDownloadWithError(_ error: Error) {}

    func showUpdateNotFoundWithError(_ error: Error, acknowledgement: @escaping () -> Void) {
        state = .upToDate
        acknowledgement()
    }

    func showUpdaterError(_ error: Error, acknowledgement: @escaping () -> Void) {
        fail(error)
        acknowledgement()
    }

    func showDownloadInitiated(cancellation: @escaping () -> Void) {
        expectedBytes = 0
        receivedBytes = 0
        state = .downloading(nil)
    }

    func showDownloadDidReceiveExpectedContentLength(_ expectedContentLength: UInt64) {
        expectedBytes = expectedContentLength
    }

    func showDownloadDidReceiveData(ofLength length: UInt64) {
        receivedBytes += length
        state = .downloading(Self.fraction(received: receivedBytes, expected: expectedBytes))
    }

    func showDownloadDidStartExtractingUpdate() {
        state = .preparing
    }

    func showExtractionReceivedProgress(_ progress: Double) {}

    /// Il consenso è già stato dato con il clic su "Aggiorna e riavvia".
    func showReady(toInstallAndRelaunch reply: @escaping (SPUUserUpdateChoice) -> Void) {
        reply(.install)
    }

    func showInstallingUpdate(withApplicationTerminated applicationTerminated: Bool, retryTerminatingApplication: @escaping () -> Void) {
        state = .preparing
    }

    func showUpdateInstalledAndRelaunched(_ relaunched: Bool, acknowledgement: @escaping () -> Void) {
        acknowledgement()
    }

    func showUpdateInFocus() {}

    /// Fine della sessione. Se arriva a metà e senza errori, è stata annullata la richiesta
    /// della password di amministratore.
    func dismissUpdateInstallation() {
        proceed = nil
        if state.isInstalling { state = .failed(.cancelled) }
    }
}

// MARK: - Controlli in background

extension AppUpdater: SPUUpdaterDelegate {
    func updaterDidNotFindUpdate(_ updater: SPUUpdater, error: Error) {
        state = .upToDate
    }

    func updater(_ updater: SPUUpdater, didAbortWithError error: Error) {
        fail(error)
    }

    /// Installazione automatica: non riavvia da sola, perché potrebbe interrompere una pulizia.
    /// Sparkle installa alla chiusura dell'app; il pulsante permette di farlo subito.
    func updater(
        _ updater: SPUUpdater,
        willInstallUpdateOnQuit item: SUAppcastItem,
        immediateInstallationBlock immediateInstallHandler: @escaping () -> Void
    ) -> Bool {
        proceed = immediateInstallHandler
        state = .ready(item.displayVersionString)
        return true
    }
}
