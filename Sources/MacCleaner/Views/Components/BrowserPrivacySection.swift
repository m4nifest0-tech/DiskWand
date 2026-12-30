import SwiftUI
import AppKit

/// Cronologia e cookie dei browser. Disattivata di default: finché l'utente non la
/// attiva, MacCleaner non cerca nemmeno questi file. Niente è mai preselezionato.
struct BrowserPrivacySection: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var exclusions: ExclusionStore

    @State private var result = BrowserPrivacyScanner.ScanResult()
    @State private var selection: Set<URL> = []
    @State private var runningBrowsers: Set<String> = []
    @State private var showConfirmation = false
    @State private var lastFailures: [TrashService.Failure] = []

    private var selectedItems: [BrowserPrivacyItem] { result.items.filter { selection.contains($0.id) } }

    private var confirmTitle: String {
        settings.language == .italian
            ? "Spostare cronologia o cookie nel Cestino (\(selection.count) voci)?"
            : "Move history or cookies to the Trash (\(selection.count) entries)?"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Toggle(settings.t("browser.privacy.toggle"), isOn: $settings.browserPrivacyEnabled)
                Spacer()
                if settings.browserPrivacyEnabled {
                    Button { refresh() } label: { Image(systemName: "arrow.clockwise") }
                        .buttonStyle(.borderless)
                        .help(settings.t("cache.scan"))
                    DryRunButton(isDisabled: selection.isEmpty) {
                        CleanupPreview(entries: selectedItems.flatMap { item in
                            ([item.database] + item.sidecars).map {
                                .init(path: $0.url, sizeBytes: $0.sizeBytes, action: .moveToTrash, category: item.kind.rawValue)
                            }
                        })
                    }
                    Button(role: .destructive) {
                        showConfirmation = true
                    } label: {
                        Label(settings.t("common.move_to_trash"), systemImage: "trash")
                    }
                    .disabled(selection.isEmpty)
                }
            }
            Text(settings.t("browser.privacy.explanation"))
                .font(.caption)
                .foregroundStyle(.secondary)

            if settings.browserPrivacyEnabled {
                if result.permissionIssues > 0 {
                    PermissionBanner(missingCount: result.permissionIssues)
                }
                if let error = lastFailures.first?.underlyingError.localizedDescription {
                    Text(error)
                        .font(.callout)
                        .foregroundStyle(.red)
                }
                if result.items.isEmpty {
                    Text(settings.t("browser.privacy.empty"))
                        .foregroundStyle(.secondary)
                } else {
                    List(result.items) { item in
                        row(item)
                    }
                    .frame(minHeight: 160)
                }
            }
        }
        .padding()
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 12))
        .onAppear { refresh() }
        .onChange(of: settings.browserPrivacyEnabled) { _, _ in refresh() }
        .confirmationDialog(confirmTitle, isPresented: $showConfirmation, titleVisibility: .visible) {
            Button(settings.t("common.move_to_trash"), role: .destructive) { cleanSelected() }
            Button(settings.t("common.cancel"), role: .cancel) {}
        } message: {
            Text(settings.t("browser.privacy.confirm_message"))
        }
    }

    private func row(_ item: BrowserPrivacyItem) -> some View {
        let isRunning = runningBrowsers.contains(item.bundleIdentifier)
        return HStack {
            Button {
                toggle(item)
            } label: {
                Image(systemName: selection.contains(item.id) ? "checkmark.square.fill" : "square")
            }
            .buttonStyle(.plain)
            .disabled(isRunning)

            Text(item.browserName)
            Text(settings.t(item.kind.titleKey))
            if let profile = item.profile {
                Text(profile)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if isRunning {
                Text(settings.t("browser.privacy.running"))
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            SizeBadge(bytes: item.sizeBytes)
        }
        .contentShape(Rectangle())
        .onTapGesture { toggle(item) }
    }

    private func toggle(_ item: BrowserPrivacyItem) {
        guard !runningBrowsers.contains(item.bundleIdentifier) else { return }
        if selection.contains(item.id) {
            selection.remove(item.id)
        } else {
            selection.insert(item.id)
        }
    }

    private func refresh() {
        selection.removeAll()
        lastFailures = []
        guard settings.browserPrivacyEnabled else {
            result = BrowserPrivacyScanner.ScanResult()
            return
        }
        result = BrowserPrivacyScanner.scan(excludedFolders: exclusions.excludedFolders)
        runningBrowsers = Set(result.items.map(\.bundleIdentifier).filter(Self.isRunning))
    }

    private func cleanSelected() {
        let outcome = BrowserPrivacyCleaner.clean(selectedItems, isRunning: Self.isRunning)
        stats.recordFreed(outcome.newlyFreedBytes)
        refresh()
        lastFailures = outcome.failures
    }

    private static func isRunning(_ bundleIdentifier: String) -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier).isEmpty
    }
}
