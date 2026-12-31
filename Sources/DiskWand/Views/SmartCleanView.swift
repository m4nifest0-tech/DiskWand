import SwiftUI

/// Pulizia con un click: esegue la stessa scansione sicura di "Cache e File
/// Temporanei" (più il flush della cache DNS, facoltativo), ma seleziona già tutto tranne il
/// Cestino, così l'utente deve solo controllare l'elenco e confermare — niente
/// selezione manuale categoria per categoria. Resta comunque richiesta UNA conferma
/// esplicita prima di spostare qualunque cosa nel Cestino: coerente con il principio
/// "nessuna cancellazione senza consenso" già seguito nel resto dell'app.
struct SmartCleanView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var stats: StatsStore
    @EnvironmentObject private var exclusions: ExclusionStore

    @State private var scanResult: CacheScanner.ScanResult?
    @State private var isScanning = false
    @State private var selection: Set<URL> = []
    /// Spento di default: è l'unica voce che chiede la password, e non libera spazio.
    @State private var flushDNS = false
    @State private var isCleaning = false
    @State private var showCleanConfirmation = false
    @State private var lastFailures: [TrashService.Failure] = []
    @State private var dnsResultMessage: String?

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

    private var hasSomethingToClean: Bool {
        !selection.isEmpty || flushDNS
    }

    private var confirmTitle: String {
        if includesTrash {
            return settings.language == .italian
                ? "Pulire \(selection.count) elementi (\(selectedSize.formattedFileSize)) ed ELIMINARE DEFINITIVAMENTE il contenuto attuale del Cestino?"
                : "Clean \(selection.count) items (\(selectedSize.formattedFileSize)) and PERMANENTLY DELETE the current Trash contents?"
        }
        let filesPart = settings.language == .italian
            ? "\(selection.count) elementi (\(selectedSize.formattedFileSize))"
            : "\(selection.count) items (\(selectedSize.formattedFileSize))"
        if flushDNS {
            return settings.language == .italian
                ? "Pulire \(filesPart) e svuotare la cache DNS?"
                : "Clean \(filesPart) and flush the DNS cache?"
        }
        return settings.language == .italian ? "Pulire \(filesPart)?" : "Clean \(filesPart)?"
    }

    private var selectionSummary: String {
        let count = selection.count + (flushDNS ? 1 : 0)
        return settings.language == .italian
            ? "\(count) selezionati · \(selectedSize.formattedFileSize)"
            : "\(count) selected · \(selectedSize.formattedFileSize)"
    }

    private var includesTrash: Bool {
        guard let scanResult else { return false }
        return scanResult.items.contains { $0.category == .trash && selection.contains($0.id) }
    }

    private var failuresText: String {
        settings.language == .italian
            ? "Non è stato possibile spostare o eliminare \(lastFailures.count) elementi."
            : "Couldn't move or delete \(lastFailures.count) items."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            explanation

            if let scanResult, !scanResult.permissionIssues.isEmpty {
                PermissionBanner(missingCount: scanResult.permissionIssues.count)
            }
            if !lastFailures.isEmpty {
                Text(failuresText)
                    .font(Typography.bodySm)
                    .foregroundStyle(Palette.danger)
            }
            if let dnsResultMessage {
                Text(dnsResultMessage)
                    .font(Typography.bodySm)
                    .foregroundStyle(Palette.inkMuted)
            }

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .actionBar(isVisible: scanResult != nil, summary: selectionSummary) { actions }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .navigationTitle(settings.t(AppSection.smartClean.titleKey))
        .scanToolbar(settings.t("cache.scan"), isBusy: isScanning || isCleaning) { Task { await runScan() } }
        .task {
            if scanResult == nil { await runScan() }
        }
        .confirmationDialog(
            confirmTitle,
            isPresented: $showCleanConfirmation,
            titleVisibility: .visible
        ) {
            Button(settings.t("smartclean.clean_button"), role: .destructive) { cleanNow() }
            Button(settings.t("common.cancel"), role: .cancel) {}
        }
    }

    @ViewBuilder
    private var actions: some View {
        DryRunButton(isDisabled: !hasSomethingToClean || isCleaning || isScanning) {
            await CleanupPreview.make(for: (scanResult?.items ?? []).filter { selection.contains($0.id) }, flushesDNS: flushDNS)
        }

        Button(role: .destructive) {
            showCleanConfirmation = true
        } label: {
            Label(settings.t("smartclean.clean_button"), systemImage: "wand.and.sparkles")
        }
        .buttonStyle(PrimaryButtonStyle(accent: settings.accentTheme))
        .disabled(!hasSomethingToClean || isCleaning || isScanning)
    }

    private var explanation: some View {
        Text(settings.t("smartclean.explanation"))
            .font(Typography.bodySm)
            .foregroundStyle(Palette.inkMuted)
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
            dnsOnlyList
        } else {
            GroupedScroll {
                dnsRow
                    .groupedRow(isFirst: true, isLast: true)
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

    /// Quando non c'è nulla da ripulire nei file, mostriamo comunque la riga DNS: il
    /// flush resta un'azione utile a sé stante.
    private var dnsOnlyList: some View {
        GroupedScroll {
            dnsRow
                .groupedRow(isFirst: true, isLast: true)
        }
    }

    private var dnsRow: some View {
        HStack {
            Button {
                flushDNS.toggle()
            } label: {
                SelectionMark(isSelected: flushDNS)
            }
            .buttonStyle(.plain)

            Image(systemName: "network")
                .font(.title2)
                .foregroundStyle(settings.accentTheme.color)
                .frame(width: 30, height: 30)

            VStack(alignment: .leading) {
                Text(settings.t("smartclean.dns_row_title"))
                    .fontWeight(.medium)
                Text(settings.t("smartclean.dns_row_subtitle"))
                    .font(Typography.caption)
                    .foregroundStyle(Palette.inkMuted)
            }
            Spacer()
        }
        .contentShape(Rectangle())
        .onTapGesture { flushDNS.toggle() }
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
        lastFailures = []
        dnsResultMessage = nil
        let result = await CacheScanner.scan(excludedFolders: exclusions.excludedFolders)
        scanResult = result
        // Seleziona automaticamente tutto tranne il Cestino: svuotarlo è un'azione
        // definitiva (non uno spostamento reversibile), quindi resta opt-in manuale.
        selection = Set(result.items.filter { $0.category != .trash }.map(\.id))
        isScanning = false
    }

    private func cleanNow() {
        guard let scanResult else { return }
        let itemsToClean = scanResult.items.filter { selection.contains($0.id) }
        isCleaning = true
        Task {
            var failures: [TrashService.Failure] = []
            var dnsMessage: String?
            if !itemsToClean.isEmpty {
                let outcome = TrashService.clean(itemsToClean)
                failures = outcome.failures
                stats.recordFreed(outcome.newlyFreedBytes)
            }

            if flushDNS {
                let result = await NetworkCacheService.flushDNSCache()
                dnsMessage = result.success ? settings.t("smartclean.dns_success") : result.errorMessage
            }

            isCleaning = false
            await runScan()
            // Dopo la scansione, che azzera gli esiti precedenti.
            lastFailures = failures
            dnsResultMessage = dnsMessage
        }
    }
}
