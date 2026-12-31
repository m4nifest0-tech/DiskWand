import SwiftUI
import AppKit

/// "Spazio Nascosto": dati voluminosi che vanno scelti uno per uno. Niente è mai
/// preselezionato, e i dati personali si analizzano solo se attivati qui.
struct StorageView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var exclusions: ExclusionStore

    @State private var scanResult: StorageScanner.ScanResult?
    @State private var isScanning = false
    @State private var isCleaning = false
    @State private var selection: Set<URL> = []
    @State private var showCleanConfirmation = false
    @State private var lastFailures: [TrashService.Failure] = []

    private var items: [StorageItem] { scanResult?.items ?? [] }
    private var selectedItems: [StorageItem] { items.filter { selection.contains($0.id) } }
    private var selectedSize: Int64 { selectedItems.reduce(0) { $0 + $1.sizeBytes } }
    private var isBusy: Bool { isScanning || isCleaning }

    private var groupedItems: [(StorageGroup, [StorageItem])] {
        let grouped = Dictionary(grouping: items, by: \.group)
        return StorageGroup.allCases.compactMap { group in grouped[group].map { (group, $0) } }
    }

    private var confirmTitle: String {
        settings.language == .italian
            ? "Rimuovere \(selection.count) elementi (\(selectedSize.formattedFileSize))?"
            : "Remove \(selection.count) items (\(selectedSize.formattedFileSize))?"
    }

    private var confirmMessage: String {
        var lines: [String] = []
        let permanent = selectedItems.filter(\.isPermanentDeletion).count
        if permanent > 0 {
            lines.append(settings.language == .italian
                ? "\(permanent) simulatori verranno ELIMINATI DEFINITIVAMENTE, senza passare dal Cestino."
                : "\(permanent) simulators will be PERMANENTLY DELETED, bypassing the Trash.")
        }
        if selectedItems.contains(where: { $0.group == .iosBackups }) {
            lines.append(settings.t("storage.confirm_backup"))
        }
        if permanent < selectedItems.count {
            lines.append(settings.t("storage.confirm_trash"))
        }
        return lines.joined(separator: "\n\n")
    }

    private var failuresText: String {
        let base = settings.language == .italian
            ? "Non è stato possibile rimuovere \(lastFailures.count) elementi."
            : "Couldn't remove \(lastFailures.count) items."
        return [base, lastFailures.first?.underlyingError.localizedDescription].compactMap { $0 }.joined(separator: " ")
    }

    private var selectionSummary: String {
        settings.language == .italian
            ? "\(selection.count) selezionati · \(selectedSize.formattedFileSize)"
            : "\(selection.count) selected · \(selectedSize.formattedFileSize)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Text(settings.t("storage.explanation"))
                .font(Typography.bodySm)
                .foregroundStyle(Palette.inkMuted)
            personalDataToggle

            if let issues = scanResult?.permissionIssues, !issues.isEmpty {
                PermissionBanner(missingCount: issues.count)
            }
            if !lastFailures.isEmpty {
                Text(failuresText)
                    .font(Typography.bodySm)
                    .foregroundStyle(Palette.danger)
            }

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .panel()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .navigationTitle(settings.t(AppSection.storage.titleKey))
        .task {
            if scanResult == nil { await runScan() }
        }
        .confirmationDialog(confirmTitle, isPresented: $showCleanConfirmation, titleVisibility: .visible) {
            Button(settings.t("storage.remove_button"), role: .destructive) { cleanSelected() }
            Button(settings.t("common.cancel"), role: .cancel) {}
        } message: {
            Text(confirmMessage)
        }
    }

    private var header: some View {
        HStack {
            Button {
                Task { await runScan() }
            } label: {
                Label(settings.t("cache.scan"), systemImage: "arrow.clockwise")
            }
            .disabled(isBusy)

            if isBusy {
                ProgressView().controlSize(.small)
            }

            Spacer()

            if !selection.isEmpty {
                Text(selectionSummary)
                    .foregroundStyle(Palette.inkMuted)
            }

            DryRunButton(isDisabled: selection.isEmpty || isBusy) {
                CleanupPreview(entries: selectedItems.map {
                    .init(
                        path: $0.path,
                        sizeBytes: $0.sizeBytes,
                        action: $0.isPermanentDeletion ? .deletePermanently : .moveToTrash,
                        category: $0.group.rawValue
                    )
                })
            }

            Button(role: .destructive) {
                showCleanConfirmation = true
            } label: {
                Label(settings.t("storage.remove_selected"), systemImage: "trash")
            }
            .disabled(selection.isEmpty || isBusy)
        }
    }

    private var personalDataToggle: some View {
        VStack(alignment: .leading, spacing: 2) {
            Toggle(settings.t("storage.personal_toggle"), isOn: $settings.scanPersonalData)
                .disabled(isBusy)
                .onChange(of: settings.scanPersonalData) { _, _ in
                    Task { await runScan() }
                }
            Text(settings.t("storage.personal_hint"))
                .font(Typography.caption)
                .foregroundStyle(Palette.inkMuted)
        }
    }

    @ViewBuilder
    private var content: some View {
        if isScanning && scanResult == nil {
            VStack {
                Spacer()
                ProgressView(settings.t("cache.scanning"))
                Spacer()
            }
        } else if items.isEmpty {
            ContentUnavailableView(settings.t("storage.empty"), systemImage: "checkmark.circle")
        } else {
            List {
                ForEach(groupedItems, id: \.0) { group, items in
                    Section {
                        Text(settings.t(group.noteKey))
                            .font(Typography.caption)
                            .foregroundStyle(Palette.inkMuted)
                        ForEach(items) { item in
                            itemRow(item)
                        }
                    } header: {
                        HStack {
                            Text(settings.t(group.titleKey))
                            Spacer()
                            SizeBadge(bytes: items.reduce(0) { $0 + $1.sizeBytes })
                        }
                    }
                }
            }
        }
    }

    private func itemRow(_ item: StorageItem) -> some View {
        HStack {
            if item.isActionable {
                Button {
                    toggle(item)
                } label: {
                    SelectionMark(isSelected: selection.contains(item.id))
                }
                .buttonStyle(.plain)
            } else {
                Image(systemName: "info.circle")
                    .foregroundStyle(Palette.inkMuted)
                    .help(settings.t("storage.report_only"))
            }

            AppOwnerIcon(path: item.path)

            VStack(alignment: .leading) {
                HStack {
                    Text(settings.t(item.title))
                    if let detail = item.detail {
                        Text(detail).foregroundStyle(Palette.inkMuted)
                    }
                }
                Text(item.path.path)
                    .font(Typography.path)
                    .foregroundStyle(Palette.inkMuted)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()
            SizeBadge(bytes: item.sizeBytes)
            Button {
                NSWorkspace.shared.activateFileViewerSelecting([item.path])
            } label: {
                Image(systemName: "magnifyingglass")
            }
            .buttonStyle(.borderless)
            .help(settings.t("common.reveal_finder"))
        }
        .contentShape(Rectangle())
        .onTapGesture { toggle(item) }
    }

    private func toggle(_ item: StorageItem) {
        guard item.isActionable, !isBusy else { return }
        if selection.contains(item.id) {
            selection.remove(item.id)
        } else {
            selection.insert(item.id)
        }
    }

    private func runScan() async {
        isScanning = true
        selection.removeAll()
        lastFailures = []
        scanResult = await StorageScanner.scan(
            includePersonal: settings.scanPersonalData,
            excludedFolders: exclusions.excludedFolders
        )
        isScanning = false
    }

    private func cleanSelected() {
        let toClean = selectedItems
        isCleaning = true
        Task {
            let outcome = await StorageCleaner.clean(toClean)
            stats.recordFreed(outcome.newlyFreedBytes)
            isCleaning = false
            await runScan()
            // Dopo la scansione, che azzera gli errori precedenti.
            lastFailures = outcome.failures
        }
    }
}
