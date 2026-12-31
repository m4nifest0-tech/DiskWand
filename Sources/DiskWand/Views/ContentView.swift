import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var nav: NavigationState
    @EnvironmentObject private var permissions: PermissionCenter

    private var selection: Binding<AppSection?> {
        Binding(get: { nav.selection }, set: { nav.selection = $0 })
    }

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: selection)
        } detail: {
            detail
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .designSurface()
                .toolbarBackground(Palette.surface0, for: .windowToolbar)
        }
        .background(DockVisibilityTracker(hidesDockIcon: settings.hideDockIcon))
        .onAppear { applyAppearance(settings.colorSchemePreference) }
        // Rientrando da Impostazioni di Sistema lo stato dei permessi può essere cambiato.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            permissions.refresh()
        }
        .onChange(of: settings.colorSchemePreference) { _, newValue in applyAppearance(newValue) }
    }

    @ViewBuilder
    private var detail: some View {
        switch nav.selection {
        case .dashboard:
            DashboardView(selection: selection)
        case .smartClean:
            SmartCleanView()
        case .cacheCleaner:
            CacheCleanerView()
        case .restore:
            RestoreView()
        case .archScanner:
            ArchScannerView()
        case .duplicateFinder:
            DuplicateFinderView()
        case .largeFiles:
            LargeFilesView()
        case .diskExplorer:
            DiskExplorerView()
        case .storage:
            StorageView()
        case .systemData:
            SystemDataView()
        case .diskHealth:
            DiskHealthView()
        case .memoryCleaner:
            MemoryView()
        case .browserCleaner:
            BrowserCleanerView()
        case .mailAttachments:
            MailAttachmentsView()
        case .uninstaller:
            UninstallerView()
        case .loginItems:
            LoginItemsView()
        case .updateManager:
            UpdateManagerView()
        case .settings:
            SettingsView()
        case nil:
            ContentUnavailableView(settings.t("content.select_section"), systemImage: "sidebar.left")
        }
    }

    /// `.preferredColorScheme()` da solo non è affidabile su macOS per aggiornare
    /// l'aspetto di una finestra già mostrata: impostiamo direttamente l'aspetto
    /// dell'applicazione a livello AppKit, che è il modo con cui macOS applica davvero
    /// chiaro/scuro/sistema in tempo reale.
    private func applyAppearance(_ preference: ColorSchemePreference) {
        switch preference {
        case .system: NSApp.appearance = nil
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
}
