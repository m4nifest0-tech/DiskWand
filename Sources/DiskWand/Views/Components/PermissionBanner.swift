import SwiftUI
import AppKit

/// Avviso mostrato quando la scansione ha incontrato cartelle non leggibili. Se manca
/// "Accesso completo al disco" spiega come concederlo; se c'è già, non lo chiede di nuovo.
struct PermissionBanner: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var permissions: PermissionCenter
    let missingCount: Int

    private var titleText: String {
        settings.language == .italian
            ? "Alcune cartelle non sono accessibili (\(missingCount))"
            : "Some folders aren't accessible (\(missingCount))"
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lock.shield")
                .foregroundStyle(Palette.warning)
            VStack(alignment: .leading, spacing: 4) {
                Text(titleText)
                    .fontWeight(.semibold)
                if permissions.fullDiskAccess == .granted {
                    Text(settings.t("permission.still_protected"))
                        .font(Typography.bodySm)
                        .foregroundStyle(Palette.inkMuted)
                } else {
                    FullDiskAccessGuide()
                }
            }
            Spacer()
        }
        .banner(Palette.warning)
    }
}

/// Promemoria in Panoramica. Si può chiudere: DiskWand funziona anche senza il permesso.
struct FullDiskAccessReminder: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var permissions: PermissionCenter

    var body: some View {
        if permissions.showsReminder {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "lock.shield")
                    .foregroundStyle(Palette.warning)
                VStack(alignment: .leading, spacing: 4) {
                    Text(settings.t(permissions.wasLost ? "permission.lost_title" : "permission.missing_title"))
                        .fontWeight(.semibold)
                    Text(settings.t("permission.why"))
                        .font(Typography.bodySm)
                        .foregroundStyle(Palette.inkMuted)
                    FullDiskAccessGuide()
                }
                Spacer()
                Button(settings.t("permission.not_now")) { permissions.dismissReminder() }
            }
            .banner(Palette.warning)
        }
    }
}

/// Passaggi per concedere Accesso completo al disco, diversi secondo la versione di macOS.
struct FullDiskAccessGuide: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var permissions: PermissionCenter

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if permissions.wasLost {
                Text(settings.t("permission.lost_body"))
            }
            Text(settings.t(FullDiskAccess.requiresManualAdd() ? "permission.steps_manual_add" : "permission.steps"))
            HStack(spacing: 16) {
                Button(settings.t("common.open_system_settings")) { PrivacySettingsPane.fullDiskAccess.open() }
                // Serve per trovare l'app dal pulsante "+" di Impostazioni di Sistema.
                Button(settings.t("permission.reveal_app")) {
                    NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
                }
            }
            .buttonStyle(.link)
            .foregroundStyle(settings.accentTheme.color)
        }
        .font(Typography.bodySm)
        .foregroundStyle(Palette.inkMuted)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Indicazione mostrata dopo che macOS ha bloccato la modifica di un'altra app.
struct AppManagementHint: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(settings.t("arch.app_management_hint"))
                .font(Typography.caption)
                .foregroundStyle(Palette.inkMuted)
            Button(settings.t("common.open_system_settings")) { PrivacySettingsPane.appManagement.open() }
                .buttonStyle(.link)
                .foregroundStyle(settings.accentTheme.color)
        }
    }
}

/// Riepilogo dei permessi nelle Impostazioni: a cosa servono e quando vengono chiesti.
struct PermissionsSettings: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var permissions: PermissionCenter

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            LabeledContent(settings.t("permission.full_disk_access")) {
                switch permissions.fullDiskAccess {
                case .granted:
                    Label(settings.t("permission.status_granted"), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Palette.success)
                case .missing:
                    Label(settings.t("permission.status_missing"), systemImage: "exclamationmark.circle.fill")
                        .foregroundStyle(Palette.warning)
                case .unknown:
                    Text(settings.t("permission.status_unknown"))
                }
            }
            Text(settings.t("permission.why"))
                .font(Typography.caption)
                .foregroundStyle(Palette.inkMuted)
            if permissions.fullDiskAccess != .granted {
                FullDiskAccessGuide()
            }
        }

        VStack(alignment: .leading, spacing: 4) {
            LabeledContent(settings.t("permission.app_management")) {
                Button(settings.t("common.open_system_settings")) { PrivacySettingsPane.appManagement.open() }
            }
            Text(settings.t("permission.app_management_why"))
                .font(Typography.caption)
                .foregroundStyle(Palette.inkMuted)
        }

        VStack(alignment: .leading, spacing: 4) {
            Text(settings.t("permission.admin_password"))
            Text(settings.t("permission.admin_password_why"))
                .font(Typography.caption)
                .foregroundStyle(Palette.inkMuted)
        }
    }
}
