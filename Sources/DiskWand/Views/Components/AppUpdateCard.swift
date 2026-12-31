import SwiftUI

/// Versione di DiskWand in uso e stato dell'aggiornamento, in cima ad Aggiornamenti.
struct AppUpdateCard: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var updater: AppUpdater

    private var isFailure: Bool {
        if case .failed = updater.state { return true }
        return false
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "wand.and.sparkles")
                .foregroundStyle(settings.accentTheme.color)
                .frame(width: 24, height: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(updater.currentVersion.map { "DiskWand \($0)" } ?? "DiskWand")
                Text(updater.message(settings))
                    .font(Typography.caption)
                    .foregroundStyle(isFailure ? Palette.danger : Palette.inkMuted)
            }
            Spacer()
            AppUpdateActions()
        }
        .card(padding: Spacing.space3)
    }
}

/// Pulsante o avanzamento adatto allo stato dell'aggiornamento.
struct AppUpdateActions: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var updater: AppUpdater
    @Environment(\.openURL) private var openURL

    var body: some View {
        switch updater.state {
        case .available, .ready:
            Button(settings.t("appupdate.install")) { updater.install() }
                // Usato dalla prova in Scripts/check_app_update.sh.
                .accessibilityIdentifier("appupdate.install")
                .buttonStyle(PrimaryButtonStyle(accent: settings.accentTheme))
        case .downloading(let fraction?):
            ProgressView(value: fraction)
                .frame(width: 90)
        case .downloading, .preparing, .checking:
            ProgressView()
                .controlSize(.small)
        case .failed(let failure):
            if failure == .permission {
                Button(settings.t("common.open_system_settings")) {
                    openURL(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AppBundles")!)
                }
            }
            Button(settings.t("appupdate.retry")) { updater.check() }
            openPageButton
        case .idle, .upToDate:
            if !updater.isSupported { openPageButton }
        }
    }

    private var openPageButton: some View {
        Button(settings.t("appupdate.open_release")) { openURL(AppUpdater.releasesPage) }
    }
}

extension AppUpdater {
    func message(_ settings: AppSettings) -> String {
        guard isSupported else { return settings.t("appupdate.unsupported") }
        switch state {
        case .idle: return settings.t("appupdate.not_checked")
        case .checking: return settings.t("updates.checking")
        case .upToDate: return settings.t("appupdate.up_to_date")
        case .available(let version): return "\(settings.t("appupdate.available")): \(version)"
        case .downloading: return settings.t("appupdate.downloading")
        case .preparing: return settings.t("appupdate.preparing")
        case .ready(let version): return "\(version): \(settings.t("appupdate.ready"))"
        case .failed(.check): return settings.t("appupdate.failed")
        case .failed(.permission): return settings.t("appupdate.failed_permission")
        case .failed(.location): return settings.t("appupdate.failed_location")
        case .failed(.cancelled): return settings.t("appupdate.failed_cancelled")
        case .failed(.install): return settings.t("appupdate.failed_install")
        }
    }
}
