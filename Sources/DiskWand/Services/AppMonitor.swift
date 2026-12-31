import SwiftUI
import UserNotifications

/// Controllo periodico dello spazio libero mentre l'app è aperta, anche solo nella barra dei menù.
@MainActor
final class AppMonitor: ObservableObject {
    @Published private(set) var isLowOnSpace = false
    @Published private(set) var freeBytes: Int64 = 0

    private let settings: AppSettings
    private let defaults: UserDefaults
    private let notifications = LowSpaceNotifier()
    private var loop: Task<Void, Never>?

    private static let interval: Duration = .seconds(10 * 60)

    private enum Keys {
        static let alertedThreshold = "lowSpaceAlertedThresholdGB"
    }

    init(settings: AppSettings, defaults: UserDefaults = .standard) {
        self.settings = settings
        self.defaults = defaults
    }

    func start() {
        guard loop == nil else { return }
        loop = Task { [weak self] in
            while !Task.isCancelled {
                self?.checkFreeSpace()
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
