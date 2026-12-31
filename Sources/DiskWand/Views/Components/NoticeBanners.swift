import SwiftUI

/// Avvisi in cima alla Panoramica: spazio sotto la soglia e nuova versione disponibile.
struct NoticeBanners: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var monitor: AppMonitor
    @Environment(\.openURL) private var openURL
    @Binding var selection: AppSection?

    var body: some View {
        if monitor.isLowOnSpace {
            banner(
                systemImage: "exclamationmark.triangle.fill",
                color: Palette.warning,
                title: settings.t("lowspace.title"),
                message: monitor.lowSpaceMessage
            ) {
                Button(settings.t("menubar.open_smart_clean")) { selection = .smartClean }
            }
        }
        if let version = monitor.availableUpdate {
            banner(
                systemImage: "arrow.down.circle.fill",
                color: settings.accentTheme.color,
                title: settings.t("appupdate.available"),
                message: "DiskWand \(version)"
            ) {
                Button(settings.t("appupdate.open_release")) { openURL(AppUpdateChecker.releasesPage) }
            }
        }
    }

    private func banner(
        systemImage: String,
        color: Color,
        title: String,
        message: String,
        @ViewBuilder action: () -> some View
    ) -> some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .foregroundStyle(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.semibold)
                Text(message)
                    .font(Typography.bodySm)
                    .foregroundStyle(Palette.inkMuted)
            }
            Spacer()
            action()
        }
        .banner(color)
    }
}
