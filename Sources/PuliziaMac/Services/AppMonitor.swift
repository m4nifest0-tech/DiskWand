import SwiftUI
import UserNotifications

/// Controlli periodici mentre l'app è aperta, anche solo nella barra dei menù: spazio
/// libero sotto la soglia e nuove versioni di PuliziaMac.
@MainActor
final class AppMonitor: ObservableObject {
    enum UpdateStatus: Equatable {
        case idle
        case checking
        case failed
    }

    @Published private(set) var isLowOnSpace = false
    @Published private(set) var freeBytes: Int64 = 0
    @Published private(set) var latestVersion: AppVersion?
    @Published private(set) var updateStatus: UpdateStatus = .idle

    let currentVersion: AppVersion?

    /// Nuova versione da proporre, solo se quella in uso è nota e più vecchia.
    var availableUpdate: AppVersion? {
        guard let currentVersion, let latestVersion, latestVersion > currentVersion else { return nil }
        return latestVersion
    }

    private let settings: AppSettings
    private let defaults: UserDefaults
    private let notifications = LowSpaceNotifier()
    private var loop: Task<Void, Never>?

    private static let interval: Duration = .seconds(10 * 60)
    private static let updateCheckInterval: TimeInterval = 24 * 60 * 60

    private enum Keys {
        static let alertedThreshold = "lowSpaceAlertedThresholdGB"
        static let lastUpdateCheck = "appUpdateLastCheck"
        static let latestVersion = "appUpdateLatestVersion"
    }

    init(settings: AppSettings, defaults: UserDefaults = .standard, currentVersion: AppVersion? = .current) {
        self.settings = settings
        self.defaults = defaults
        self.currentVersion = currentVersion
        latestVersion = defaults.string(forKey: Keys.latestVersion).flatMap(AppVersion.init)
    }

    func start() {
        guard loop == nil else { return }
        loop = Task { [weak self] in
            while !Task.isCancelled {
                self?.checkFreeSpace()
                await self?.checkForUpdateIfDue()
                try? await Task.sleep(for: Self.interval)
            }
        }
    }

    func checkFreeSpace() {
        guard let disk = DiskOverview.current() else { return }
        evaluateFreeSpace(disk.freeBytes)
    }

    func evaluateFreeSpace(_ bytes: Int64) {
        freeBytes = bytes
        guard settings.lowSpaceAlertEnabled else {
            isLowOnSpace = false
            defaults.removeObject(forKey: Keys.alertedThreshold)
            return
        }
        let threshold = settings.lowSpaceThresholdGB
        isLowOnSpace = LowSpaceAlert.isLow(freeBytes: bytes, thresholdGB: threshold)

        var alert = LowSpaceAlert(alertedThresholdGB: defaults.object(forKey: Keys.alertedThreshold) as? Int)
        let shouldAlert = alert.shouldAlert(freeBytes: bytes, thresholdGB: threshold)
        defaults.set(alert.alertedThresholdGB, forKey: Keys.alertedThreshold)
        if shouldAlert {
            notifications.send(title: settings.t("lowspace.title"), body: lowSpaceMessage)
        }
    }

    var lowSpaceMessage: String {
        settings.language == .italian
            ? "Restano \(freeBytes.formattedFileSize) liberi, sotto la soglia di \(settings.lowSpaceThresholdGB) GB."
            : "\(freeBytes.formattedFileSize) free, below the \(settings.lowSpaceThresholdGB) GB threshold."
    }

    private func checkForUpdateIfDue() async {
        guard settings.checksForAppUpdates,
              Self.isUpdateCheckDue(last: defaults.object(forKey: Keys.lastUpdateCheck) as? Date, now: Date()) else { return }
        await checkForUpdate()
    }

    /// Un ultimo controllo nel futuro (orologio corretto all'indietro) non blocca i successivi.
    nonisolated static func isUpdateCheckDue(last: Date?, now: Date) -> Bool {
        guard let last, last <= now else { return true }
        return now.timeIntervalSince(last) >= updateCheckInterval
    }

    func checkForUpdate() async {
        guard updateStatus != .checking else { return }
        updateStatus = .checking
        do {
            let version = try await AppUpdateChecker.latestVersion()
            latestVersion = version
            defaults.set(version.description, forKey: Keys.latestVersion)
            defaults.set(Date(), forKey: Keys.lastUpdateCheck)
            updateStatus = .idle
        } catch {
            updateStatus = .failed
        }
    }
}

/// Notifica di sistema per lo spazio in esaurimento. Il permesso viene chiesto da macOS al
/// primo avviso; se è negato restano gli avvisi in Panoramica e nella barra dei menù.
@MainActor
private final class LowSpaceNotifier: NSObject, UNUserNotificationCenterDelegate {
    func send(title: String, body: String) {
        // Fuori da un bundle .app (es. `swift run`) il centro notifiche termina il processo.
        guard Bundle.main.bundleURL.pathExtension == "app" else { return }
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        Task {
            guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            // Identificatore fisso: un nuovo avviso sostituisce il precedente.
            try? await center.add(UNNotificationRequest(identifier: "low-space", content: content, trigger: nil))
        }
    }

    /// Senza questo metodo macOS non mostra le notifiche dell'app in primo piano.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list]
    }
}
