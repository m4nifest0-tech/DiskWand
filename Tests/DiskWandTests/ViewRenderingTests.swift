import AppKit
import SwiftUI
import Testing
@testable import DiskWand

/// Disegna davvero componenti e schermate con dati finti e preferenze usa e getta: una view che
/// compila può comunque mandare in crash l'app quando viene mostrata.
///
/// Mancano le sezioni che all'apertura analizzano il disco o interrogano altri programmi: qui
/// toccherebbero file veri. Per quelle vale `ViewCycleTests`, più il controllo a mano.
@MainActor
struct ViewRenderingTests {
    private let settings: AppSettings
    private let defaults: UserDefaults

    init() throws {
        // Una view che contiene se stessa interromperebbe tutti i test senza dire quale:
        // meglio fermarsi prima, con il suo nome.
        let cycles = ViewCycles.find(in: try ViewCycles.appSources())
        try #require(cycles.isEmpty)
        _ = NSApplication.shared
        defaults = UserDefaults(suiteName: "DiskWandTests.\(UUID().uuidString)")!
        settings = AppSettings(defaults: defaults)
    }

    /// Dimensioni della view dopo averla disegnata.
    @discardableResult
    private func render<Content: View>(_ view: Content, fullDiskAccess: FullDiskAccess.Status = .missing) -> CGSize {
        let host = NSHostingView(
            rootView: view
                .environmentObject(settings)
                .environmentObject(StatsStore(defaults: defaults))
                .environmentObject(ExclusionStore(defaults: defaults))
                .environmentObject(NavigationState())
                .environmentObject(AppMonitor(settings: settings, defaults: defaults))
                .environmentObject(AppUpdater())
                .environmentObject(PermissionCenter(defaults: defaults, probe: { fullDiskAccess }))
        )
        let size = host.fittingSize
        host.frame = CGRect(x: 0, y: 0, width: 1000, height: 700)
        host.layoutSubtreeIfNeeded()
        if let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
            host.cacheDisplay(in: host.bounds, to: bitmap)
        }
        return size
    }

    private let entries = [
        DiskExplorerEntry(path: URL(fileURLWithPath: "/finto/Film"), sizeBytes: 3_000_000_000, isDirectory: true),
        DiskExplorerEntry(path: URL(fileURLWithPath: "/finto/note.txt"), sizeBytes: 1_000, isDirectory: false)
    ]

    @Test(arguments: [true, false])
    func selectionMark(isSelected: Bool) {
        let size = render(SelectionMark(isSelected: isSelected))
        #expect(size.width > 0 && size.height > 0)
    }

    /// Stessa struttura delle righe in cui la 1.9.0 andava in crash.
    @Test func listRows() {
        render(List(entries) { entry in
            HStack {
                Button {} label: { SelectionMark(isSelected: entry.isDirectory) }
                    .buttonStyle(.plain)
                AppIconView(path: entry.path, size: 20)
                AppOwnerIcon(path: entry.path)
                Text(entry.name)
                SizeBadge(bytes: entry.sizeBytes)
                QuickLookButton(url: entry.path)
            }
        })
    }

    @Test func groupedRowsWithActionBar() {
        render(GroupedScroll {
            Section {
                ForEach(entries) { entry in
                    Text(entry.name)
                        .groupedRow(isFirst: entry.id == entries.first?.id, isLast: entry.id == entries.last?.id)
                }
            } header: {
                GroupHeader(title: "Gruppo", bytes: 3_000_001_000)
            }
        }
        .actionBar(isVisible: true, summary: "1 selezionato") {
            Button("Pulisci") {}
                .buttonStyle(PrimaryButtonStyle(accent: settings.accentTheme))
        }
        .scanToolbar("Scansiona", isBusy: true) {})
    }

    @Test func spaceBreakdown() {
        render(SpaceBreakdownView(
            entries: entries,
            isSelected: { $0.isDirectory },
            isExcluded: { !$0.isDirectory },
            onToggleSelection: { _ in },
            onNavigate: { _ in }
        ))
    }

    @Test func sharedComponents() {
        render(VStack {
            DryRunButton(isDisabled: false) { CleanupPreview(entries: []) }
            AppUpdateCard()
            AppManagementHint()
            NoticeBanners(selection: .constant(.dashboard))
        })
    }

    @Test(arguments: [FullDiskAccess.Status.granted, .missing, .unknown])
    func permissionViews(status: FullDiskAccess.Status) {
        render(VStack {
            PermissionBanner(missingCount: 2)
            FullDiskAccessReminder()
            PermissionsSettings()
        }, fullDiskAccess: status)
    }

    @Test(arguments: AppLanguage.allCases)
    func screensThatDoNotScan(language: AppLanguage) {
        settings.language = language
        render(SidebarView(selection: .constant(.dashboard)))
        render(DashboardView(selection: .constant(.dashboard)))
        render(DuplicateFinderView())
        render(LargeFilesView())
        render(SettingsView())
        render(MenuBarContentView())
    }
}
