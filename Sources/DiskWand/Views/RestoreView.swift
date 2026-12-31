import SwiftUI
import AppKit

/// Elenca ciò che DiskWand ha spostato nel Cestino e lo riporta nella posizione originale.
@MainActor
struct RestoreView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var stats: StatsStore

    @State private var scanResult: RestoreService.ScanResult?
    @State private var isScanning = false
    @State private var isRestoring = false
    @State private var selection: Set<URL> = []
    @State private var restoredCount = 0
    @State private var conflicts: [RestoreService.Item] = []
    @State private var failures: [TrashService.Failure] = []

    private var items: [RestoreService.Item] { scanResult?.items ?? [] }
    private var isBusy: Bool { isScanning || isRestoring }
    private var allSelected: Bool { selection.count == items.count }

    private var selectionSummary: String {
        let size = items.filter { selection.contains($0.id) }.reduce(0) { $0 + $1.sizeBytes }.formattedFileSize
        return settings.language == .italian
            ? "\(selection.count) selezionati · \(size)"
            : "\(selection.count) selected · \(size)"
    }

    private var restoredText: String {
        settings.language == .italian
            ? "Elementi ripristinati: \(restoredCount)."
            : "Items restored: \(restoredCount)."
    }

    private var conflictsText: String {
        settings.language == .italian
            ? "Elementi lasciati nel Cestino perché la posizione originale è occupata: \(conflicts.count)."
            : "Items left in the Trash because their original location is in use: \(conflicts.count)."
    }

    private var failuresText: String {
        let detail = failures.first?.underlyingError.localizedDescription ?? ""
        return settings.language == .italian
            ? "Elementi non ripristinati: \(failures.count). Dettaglio: \(detail)"
            : "Items not restored: \(failures.count). Detail: \(detail)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Text(settings.t("restore.explanation"))
                .font(Typography.bodySm)
                .foregroundStyle(Palette.inkMuted)

            if let scanResult, !scanResult.unreadable.isEmpty {
                PermissionBanner(missingCount: scanResult.unreadable.count)
            }
            messages

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .panel()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .navigationTitle(settings.t(AppSection.restore.titleKey))
        .task { await runScan() }
    }

    private var header: some View {
        HStack {
            Button {
                clearMessages()
                Task { await runScan() }
            } label: {
                Label(settings.t("restore.refresh_button"), systemImage: "arrow.clockwise")
            }
            .disabled(isBusy)

            if !items.isEmpty {
                Button(settings.t(allSelected ? "restore.deselect_all" : "restore.select_all")) {
                    selection = allSelected ? [] : Set(items.map(\.id))
                }
                .disabled(isBusy)
            }

            if isBusy {
                ProgressView().controlSize(.small)
            }

            Spacer()

            if !selection.isEmpty {
                Text(selectionSummary)
                    .foregroundStyle(Palette.inkMuted)
            }

            Button {
                restore(items.filter { selection.contains($0.id) }, onConflict: .skip)
            } label: {
                Label(settings.t("restore.button"), systemImage: "arrow.uturn.backward")
            }
            .disabled(selection.isEmpty || isBusy)
        }
    }

    @ViewBuilder
    private var messages: some View {
        if restoredCount > 0 {
            Text(restoredText)
                .font(Typography.bodySm)
                .foregroundStyle(Palette.inkMuted)
        }
        if !conflicts.isEmpty {
            HStack {
                Text(conflictsText)
                    .font(Typography.bodySm)
                    .foregroundStyle(Palette.warning)
                Button(settings.t("restore.rename_button")) {
                    restore(conflicts, onConflict: .rename(suffix: settings.t("restore.rename_suffix")))
                }
                .disabled(isBusy)
            }
        }
        if !failures.isEmpty {
            Text(failuresText)
                .font(Typography.bodySm)
                .foregroundStyle(Palette.danger)
        }
    }

    @ViewBuilder
    private var content: some View {
        if scanResult == nil {
            VStack {
                Spacer()
                ProgressView(settings.t("cache.scanning"))
                Spacer()
            }
        } else if items.isEmpty {
            ContentUnavailableView(settings.t("restore.empty"), systemImage: "arrow.uturn.backward.circle")
        } else {
            List(items) { item in
                itemRow(item)
            }
        }
    }

    private func itemRow(_ item: RestoreService.Item) -> some View {
        HStack {
            Button {
                toggle(item)
            } label: {
                SelectionMark(isSelected: selection.contains(item.id))
            }
            .buttonStyle(.plain)

            AppOwnerIcon(path: item.originalURL, currentPath: item.record.trashedURL)

            VStack(alignment: .leading) {
                Text(item.originalURL.lastPathComponent)
                Text(item.originalURL.path)
                    .font(Typography.path)
                    .foregroundStyle(Palette.inkMuted)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            if item.hasConflict {
                Text(settings.t("restore.conflict_badge"))
                    .font(Typography.caption)
                    .badge(Palette.warning)
                    .help(settings.t("restore.conflict_tooltip"))
            }

            Spacer()
            Text(item.record.trashedAt, format: .dateTime.day().month().year().hour().minute())
                .font(Typography.caption)
                .foregroundStyle(Palette.inkMuted)
            SizeBadge(bytes: item.sizeBytes)

            Button {
                NSWorkspace.shared.activateFileViewerSelecting([item.record.trashedURL])
            } label: {
                Image(systemName: "finder")
            }
            .buttonStyle(.borderless)
            .help(settings.t("common.reveal_finder"))
        }
        .contentShape(Rectangle())
        .onTapGesture { toggle(item) }
    }

    private func toggle(_ item: RestoreService.Item) {
        if selection.contains(item.id) {
            selection.remove(item.id)
        } else {
            selection.insert(item.id)
        }
    }

    private func clearMessages() {
        restoredCount = 0
        conflicts = []
        failures = []
    }

    private func runScan() async {
        isScanning = true
        let result = await RestoreService.scan()
        scanResult = result
        selection.formIntersection(result.items.map(\.id))
        isScanning = false
    }

    private func restore(_ chosen: [RestoreService.Item], onConflict policy: RestoreService.ConflictPolicy) {
        clearMessages()
        isRestoring = true
        Task {
            let outcome = await RestoreService.restore(chosen, onConflict: policy)
            stats.recordRestored(outcome.bytesNoLongerFreed)
            await runScan()
            restoredCount = outcome.restored.count
            conflicts = outcome.conflicts
            failures = outcome.failures
            isRestoring = false
        }
    }
}
