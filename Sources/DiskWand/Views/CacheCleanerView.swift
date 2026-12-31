import SwiftUI

struct CacheCleanerView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var exclusions: ExclusionStore
    @State private var scanResult: CacheScanner.ScanResult?
    @State private var isScanning = false
    @State private var selection: Set<URL> = []
    @State private var scanTask: Task<Void, Never>?
    @State private var isCleaning = false
    @State private var showCleanConfirmation = false
    @State private var lastFailures: [TrashService.Failure] = []

    private var groupedItems: [(CleanableCategory, [CleanableItem])] {
        guard let scanResult else { return [] }
        let grouped = Dictionary(grouping: scanResult.items, by: \.category)
        return CleanableCategory.allCases.compactMap { category in
            guard let items = grouped[category], !items.isEmpty else { return nil }
            return (category, items)
        }
    }

    private var selectedSize: Int64 {
        guard let scanResult else { return 0 }
        return scanResult.items.filter { selection.contains($0.id) }.reduce(0) { $0 + $1.sizeBytes }
    }

    private var includesTrash: Bool {
        guard let scanResult else { return false }
        return scanResult.items.contains { $0.category == .trash && selection.contains($0.id) }
    }

    private var confirmTrashTitle: String {
        if includesTrash {
            return settings.language == .italian
                ? "Spostare gli elementi nel Cestino ed ELIMINARE DEFINITIVAMENTE il contenuto attuale del Cestino (\(selection.count) voci, \(selectedSize.formattedFileSize))?"
                : "Move items to the Trash and PERMANENTLY DELETE the current Trash contents (\(selection.count) entries, \(selectedSize.formattedFileSize))?"
        }
        return settings.language == .italian
            ? "Spostare \(selection.count) elementi (\(selectedSize.formattedFileSize)) nel Cestino?"
            : "Move \(selection.count) items (\(selectedSize.formattedFileSize)) to the Trash?"
    }

    private var failuresText: String {
        settings.language == .italian
            ? "Non è stato possibile spostare o eliminare \(lastFailures.count) elementi."
            : "Couldn't move or delete \(lastFailures.count) items."
    }

    private var selectionSummary: String {
        settings.language == .italian
            ? "\(selection.count) selezionati · \(selectedSize.formattedFileSize)"
            : "\(selection.count) selected · \(selectedSize.formattedFileSize)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {

            if let scanResult, !scanResult.permissionIssues.isEmpty {
                PermissionBanner(missingCount: scanResult.permissionIssues.count)
            }

            if !lastFailures.isEmpty {
                Text(failuresText)
                    .font(Typography.bodySm)
                    .foregroundStyle(Palette.danger)
            }

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .actionBar(isVisible: !(scanResult?.items ?? []).isEmpty, summary: selectionSummary) { actions }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .navigationTitle(settings.t(AppSection.cacheCleaner.titleKey))
        .scanToolbar(settings.t("cache.scan"), isBusy: isScanning || isCleaning) { Task { await runScan() } }
        .task {
            if scanResult == nil { await runScan() }
        }
        .confirmationDialog(
            confirmTrashTitle,
            isPresented: $showCleanConfirmation,
            titleVisibility: .visible
        ) {
            Button(settings.t("common.move_to_trash"), role: .destructive) {
                cleanSelected()
            }
            Button(settings.t("common.cancel"), role: .cancel) {}
        }
    }

    @ViewBuilder
    private var actions: some View {
        DryRunButton(isDisabled: selection.isEmpty || isCleaning || isScanning) {
            await CleanupPreview.make(for: (scanResult?.items ?? []).filter { selection.contains($0.id) })
        }

        Button(role: .destructive) {
            showCleanConfirmation = true
        } label: {
            Label(settings.t("cache.clean_selected"), systemImage: "trash")
        }
        .buttonStyle(PrimaryButtonStyle(accent: settings.accentTheme))
        .disabled(selection.isEmpty || isCleaning)
    }

    @ViewBuilder
    private var content: some View {
        if isScanning && scanResult == nil {
            VStack {
                Spacer()
                ProgressView(settings.t("cache.scanning"))
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let scanResult, scanResult.items.isEmpty {
            ContentUnavailableView(settings.t("cache.empty"), systemImage: "checkmark.circle")
        } else {
            GroupedScroll {
                ForEach(groupedItems, id: \.0) { category, items in
                    Section {
                        ForEach(items) { item in
                            itemRow(item)
                                .groupedRow(isFirst: item.id == items.first?.id, isLast: item.id == items.last?.id)
                        }
                    } header: {
                        GroupHeader(title: settings.t(category.titleKey), bytes: items.reduce(0) { $0 + $1.sizeBytes })
                    }
                }
            }
        }
    }

    private func title(of item: CleanableItem) -> String {
        if item.category == .trash { return settings.t(item.category.titleKey) }
        return AppOwnerIcon.appName(for: item.path) ?? item.name
    }

    private func itemRow(_ item: CleanableItem) -> some View {
        HStack {
            Button {
                toggle(item)
            } label: {
                SelectionMark(isSelected: selection.contains(item.id))
            }
            .buttonStyle(.plain)

            AppOwnerIcon(path: item.path)

            VStack(alignment: .leading) {
                Text(title(of: item))
                    .fontWeight(.medium)
                Text(item.path.path)
                    .font(Typography.path)
                    .foregroundStyle(Palette.inkMuted)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()
            SizeBadge(bytes: item.sizeBytes)
        }
        .contentShape(Rectangle())
        .onTapGesture { toggle(item) }
    }

    private func toggle(_ item: CleanableItem) {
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
        let result = await CacheScanner.scan(excludedFolders: exclusions.excludedFolders)
        scanResult = result
        isScanning = false
    }

    private func cleanSelected() {
        guard let scanResult else { return }
        let itemsToClean = scanResult.items.filter { selection.contains($0.id) }
        isCleaning = true
        Task {
            let outcome = TrashService.clean(itemsToClean)
            stats.recordFreed(outcome.newlyFreedBytes)
            isCleaning = false
            await runScan()
            // Dopo la scansione, che azzera gli errori precedenti.
            lastFailures = outcome.failures
        }
    }
}
