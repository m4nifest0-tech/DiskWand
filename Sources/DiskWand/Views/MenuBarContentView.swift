import SwiftUI
import AppKit

/// Contenuto del pannello che compare cliccando l'icona di DiskWand nella barra dei
/// menù: un colpo d'occhio su spazio libero/liberato e un accesso rapido alla finestra
/// principale, senza dover tenere l'app in primo piano.
struct MenuBarContentView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var nav: NavigationState
    @EnvironmentObject private var monitor: AppMonitor
    @EnvironmentObject private var updater: AppUpdater
    @Environment(\.openWindow) private var openWindow

    @State private var disk: DiskOverview?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let disk {
                HStack {
                    Label(settings.t("dashboard.free"), systemImage: "internaldrive")
                    Spacer()
                    Text(disk.freeBytes.formattedFileSize).monospacedDigit()
                }
                .foregroundStyle(monitor.isLowOnSpace ? Palette.warning : Palette.ink)
                HStack {
                    Label(settings.t("dashboard.used"), systemImage: "chart.pie")
                    Spacer()
                    Text(disk.usedBytes.formattedFileSize).monospacedDigit()
                }
            }

            HStack {
                Label(settings.t("dashboard.total_freed"), systemImage: "sparkles")
                Spacer()
                Text(stats.totalBytesFreed.formattedFileSize).monospacedDigit()
            }

            Divider().overlay(Palette.border)

            if let version = updater.state.installableVersion {
                MenuRow(title: "\(settings.t("appupdate.install")): \(version)", systemImage: "arrow.down.circle") {
                    // La sezione Aggiornamenti mostra l'avanzamento e gli eventuali errori.
                    open(.updateManager)
                    updater.install()
                }
            }

            MenuRow(title: settings.t("menubar.open_smart_clean"), systemImage: "wand.and.sparkles") {
                open(.smartClean)
            }

            MenuRow(title: settings.t("menubar.open_app"), systemImage: "macwindow") {
                open(nav.selection ?? .dashboard)
            }

            Divider().overlay(Palette.border)

            MenuRow(title: settings.t("menubar.quit"), systemImage: "power") {
                NSApp.terminate(nil)
            }
        }
        .padding(14)
        .frame(width: 260)
        .foregroundStyle(Palette.ink, Palette.inkMuted)
        .background(Palette.surface1)
        .onAppear {
            disk = DiskOverview.current()
            monitor.checkFreeSpace()
        }
    }

    private func open(_ section: AppSection) {
        nav.selection = section
        openWindow(id: "main")
        NSApp.activate(ignoringOtherApps: true)
    }
}

/// Riga stile menù con evidenziazione al passaggio del mouse: nel pannello del
/// MenuBarExtra (`.menuBarExtraStyle(.window)`) non è un vero NSMenu, quindi
/// l'hover va gestito a mano — altrimenti passare il mouse sulle voci non dà alcun
/// riscontro visivo.
private struct MenuRow: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(
                    isHovering ? Palette.surface2 : Color.clear,
                    in: RoundedRectangle(cornerRadius: Radius.md)
                )
        }
        .buttonStyle(.plain)
        .contentShape(Rectangle())
        .onHover { isHovering = $0 }
    }
}
