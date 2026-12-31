import SwiftUI
import AppKit

@MainActor
struct DuplicateFinderView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var exclusions: ExclusionStore
    @State private var selectedFolders: [URL] = [FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Downloads")]
    @State private var groups: [DuplicateGroup] = []
    @State private var scanTask: Task<Void, Never>?
    @State private var isScanning = false
    @State private var hasScanned = false
    @State private var wasStopped = false
    @State private var selection: Set<URL> = []
    @State private var showCleanConfirmation = false
    @State private var lastFailures: [TrashService.Failure] = []

    private var selectedSize: Int64 {
        groups.reduce(0) { $0 + $1.freedBytes(removing: selection) }
    }

    private var confirmTrashTitle: String {
        settings.language == .italian
            ? "Spostare \(selection.count) file (\(selectedSize.formattedFileSize)) nel Cestino?"
            : "Move \(selection.count) files (\(selectedSize.formattedFileSize)) to the Trash?"
    }

    private var groupsLosingEveryCopy: Int {
        DuplicateSelection.groupsLosingEveryCopy(groups, selection: selection)
    }

    private var losingEveryCopyText: String {
        settings.language == .italian
            ? "Attenzione: gruppi di cui hai selezionato tutte le copie: \(groupsLosingEveryCopy). Di quei file non ne resterà nessuna."
            : "Warning: groups with every copy selected: \(groupsLosingEveryCopy). No copy of those files will be left."
    }

    private var failuresText: String {
        settings.language == .italian
            ? "Non è stato possibile spostare \(lastFailures.count) elementi nel Cestino."
            : "Couldn't move \(lastFailures.count) items to the Trash."
    }

    private var selectionSummary: String {
        settings.language == .italian
            ? "\(selection.count) selezionati · \(selectedSize.formattedFileSize)"
            : "\(selection.count) selected · \(selectedSize.formattedFileSize)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            folderPicker
            header

            if !lastFailures.isEmpty {
                Text(failuresText)
                    .font(Typography.bodySm)
                    .foregroundStyle(Palette.danger)
            }

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .actionBar(isVisible: !groups.isEmpty && !isScanning, summary: selectionSummary) { actions }
                .panel()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .navigationTitle(settings.t(AppSection.duplicateFinder.titleKey))
        .onDisappear { scanTask?.cancel() }
        .confirmationDialog(
            confirmTrashTitle,
            isPresented: $showCleanConfirmation,
            titleVisibility: .visible
        ) {
            Button(settings.t("common.move_to_trash"), role: .destructive) { cleanSelected() }
            Button(settings.t("common.cancel"), role: .cancel) {}
        } message: {
            if groupsLosingEveryCopy > 0 {
                Text(losingEveryCopyText)
            }
        }
    }

    private var folderPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(settings.t("dup.folders_header"))
                .font(Typography.headingSm)
            HStack {
                ForEach(selectedFolders, id: \.self) { folder in
                    Text(folder.lastPathComponent)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Palette.surface2, in: RoundedRectangle(cornerRadius: Radius.sm))
                }
                Button {
                    addFolder()
                } label: {
                    Label(settings.t("dup.add_folder"), systemImage: "plus")
                }
                Spacer()
            }
        }
    }

    private var header: some View {
        HStack {
            Button {
                startScan()
            } label: {
                Label(settings.t("dup.search_button"), systemImage: "doc.on.doc")
            }
            .disabled(isScanning || selectedFolders.isEmpty)

            if isScanning {
                ProgressView().controlSize(.small)
                Button(settings.t("common.stop")) { stopScan() }
            }

            autoSelectMenu

            Spacer()
        }
    }

    @ViewBuilder
    private var actions: some View {
        DryRunButton(isDisabled: selection.isEmpty) {
            CleanupPreview(
                moving: groups.flatMap(\.files).filter { selection.contains($0.path) }.map { ($0.path, $0.sizeBytes) },
                category: "duplicate",
                reclaimableBytes: selectedSize
            )
        }

        Button(role: .destructive) {
            showCleanConfirmation = true
        } label: {
            Label(settings.t("cache.clean_selected"), systemImage: "trash")
        }
        .buttonStyle(PrimaryButtonStyle(accent: settings.accentTheme))
        .disabled(selection.isEmpty)
    }

    /// Cambia solo la selezione: non elimina nulla.
    private var autoSelectMenu: some View {
        Menu(settings.t("dup.auto_select")) {
            Button(settings.t("dup.keep_oldest")) { propose(.keepOldest) }
            Button(settings.t("dup.keep_newest")) { propose(.keepNewest) }
            Divider()
            Button(settings.t("dup.deselect_all")) { selection.removeAll() }
                .disabled(selection.isEmpty)
        }
        .fixedSize()
        .disabled(isScanning || groups.isEmpty)
        .help(settings.t("dup.auto_select_tooltip"))
    }

    private func propose(_ strategy: DuplicateSelection.Strategy) {
        selection = DuplicateSelection.proposal(for: groups, strategy: strategy)
    }

    @ViewBuilder
    private var content: some View {
        if isScanning {
            VStack {
                Spacer()
                ProgressView(settings.t("dup.analyzing"))
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if wasStopped {
            ContentUnavailableView(settings.t("common.scan_stopped"), systemImage: "stop.circle")
        } else if !hasScanned {
            ContentUnavailableView(settings.t("dup.choose_folder"), systemImage: "doc.on.doc")
        } else if groups.isEmpty {
            ContentUnavailableView(settings.t("dup.no_duplicates"), systemImage: "checkmark.circle")
        } else {
            List {
                ForEach(groups) { group in
                    Section {
                        ForEach(group.files) { file in
                            fileRow(file, in: group)
                        }
                    } header: {
                        HStack {
                            Text(identicalCopiesText(group.files.count))
                            Spacer()
                            Text(reclaimableText(group.reclaimableBytes))
                        }
                    }
                }
            }
        }
    }

    private func identicalCopiesText(_ count: Int) -> String {
        settings.language == .italian ? "\(count) copie identiche" : "\(count) identical copies"
    }

    private func reclaimableText(_ bytes: Int64) -> String {
        settings.language == .italian ? "recuperabile: \(bytes.formattedFileSize)" : "reclaimable: \(bytes.formattedFileSize)"
    }

    private func fileRow(_ file: DuplicateFile, in group: DuplicateGroup) -> some View {
        HStack {
            Button {
                toggle(file)
            } label: {
                SelectionMark(isSelected: selection.contains(file.id))
            }
            .buttonStyle(.plain)

            AppOwnerIcon(path: file.path, size: 20)

            Text(file.path.path)
                .font(Typography.path)
                .lineLimit(1)
                .truncationMode(.middle)

            if file.hasOtherHardlinks {
                sharedStorageBadge("dup.hardlink")
            } else if group.hasClone(of: file) {
                sharedStorageBadge("dup.clone")
            }

            Spacer()
            if let date = file.modificationDate {
                Text(date, format: .dateTime.day().month().year())
                    .font(Typography.caption)
                    .foregroundStyle(Palette.inkMuted)
            }
            SizeBadge(bytes: file.sizeBytes)

            QuickLookButton(url: file.path)

            Button {
                NSWorkspace.shared.activateFileViewerSelecting([file.path])
            } label: {
                Image(systemName: "finder")
            }
            .buttonStyle(.borderless)
        }
        .contentShape(Rectangle())
        .onTapGesture { toggle(file) }
    }

    private func sharedStorageBadge(_ key: String) -> some View {
        Text(settings.t(key))
            .font(Typography.caption)
            .badge(Palette.inkMuted)
            .help(settings.t("\(key)_tooltip"))
    }

    private func toggle(_ file: DuplicateFile) {
        if selection.contains(file.id) {
            selection.remove(file.id)
        } else {
            selection.insert(file.id)
        }
    }

    private func addFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url, !selectedFolders.contains(url) {
            selectedFolders.append(url)
        }
    }

    private func startScan() {
        scanTask?.cancel()
        isScanning = true
        wasStopped = false
        selection.removeAll()
        lastFailures = []
        scanTask = Task {
            // Un errore indica solo l'annullamento: lo stato è già stato aggiornato da chi
            // ha interrotto la ricerca.
            guard let found = try? await DuplicateFinder.find(in: selectedFolders, excludedFolders: exclusions.excludedFolders),
                  !Task.isCancelled else { return }
            groups = found
            hasScanned = true
            isScanning = false
        }
    }

    private func stopScan() {
        scanTask?.cancel()
        groups = []
        wasStopped = true
        isScanning = false
    }

    private func cleanSelected() {
        let selected = selection
        Task {
            let failures = TrashService.moveToTrash(
                groups.flatMap(\.files).map(\.path).filter { selected.contains($0) },
                uncounted: groups.reduce(into: []) { $0.formUnion($1.uncountedPaths(removing: selected)) }
            )
            let removed = selected.subtracting(failures.map(\.path))
            stats.recordFreed(groups.reduce(0) { $0 + $1.freedBytes(removing: removed) })
            startScan()
            // Dopo l'avvio della scansione, che azzera gli errori precedenti.
            lastFailures = failures
        }
    }
}
