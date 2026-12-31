import SwiftUI
import AppKit

/// Avviso mostrato quando la scansione ha incontrato cartelle non leggibili: di solito
/// significa che a DiskWand manca "Accesso completo al disco" in Impostazioni di Sistema.
struct PermissionBanner: View {
    @EnvironmentObject private var settings: AppSettings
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
                Text(settings.t("permission.body"))
                    .font(Typography.bodySm)
                    .foregroundStyle(Palette.inkMuted)
                Button(settings.t("common.open_system_settings")) {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.link)
                .foregroundStyle(settings.accentTheme.color)
            }
            Spacer()
        }
        .banner(Palette.warning)
    }
}
