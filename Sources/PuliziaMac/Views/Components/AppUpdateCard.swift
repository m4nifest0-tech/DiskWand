import SwiftUI

/// Versione di PuliziaMac in uso e confronto con l'ultima Release, in cima ad Aggiornamenti.
struct AppUpdateCard: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var monitor: AppMonitor
    @Environment(\.openURL) private var openURL

    private var title: String {
        monitor.currentVersion.map { "PuliziaMac \($0)" } ?? "PuliziaMac"
    }

    private var message: String {
        switch monitor.updateStatus {
        case .checking: return settings.t("updates.checking")
        case .failed: return settings.t("appupdate.failed")
        case .idle: break
        }
        guard let latest = monitor.latestVersion else { return settings.t("appupdate.not_checked") }
        if monitor.availableUpdate != nil {
            return "\(settings.t("appupdate.available")): \(latest)"
        }
        guard monitor.currentVersion != nil else {
            return "\(settings.t("appupdate.unknown_version")) \(latest)"
        }
        return settings.t("appupdate.up_to_date")
    }

    private var showsReleaseButton: Bool {
        monitor.availableUpdate != nil || (monitor.currentVersion == nil && monitor.latestVersion != nil)
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "wand.and.sparkles")
                .foregroundStyle(settings.accentTheme.color)
                .frame(width: 24, height: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(monitor.updateStatus == .failed ? Color.red : Color.secondary)
            }
            Spacer()
            if showsReleaseButton {
                Button(settings.t("appupdate.open_release")) { openURL(AppUpdateChecker.releasesPage) }
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 8))
    }
}
