import SwiftUI
import AppKit
import UniformTypeIdentifiers

/// Pulsante "Simula": mostra ciò che verrebbe pulito e permette di esportarne l'elenco.
struct DryRunButton: View {
    @EnvironmentObject private var settings: AppSettings
    let isDisabled: Bool
    let makePreview: @MainActor () async -> CleanupPreview

    @State private var preview: CleanupPreview?
    @State private var isPreparing = false

    var body: some View {
        Button {
            isPreparing = true
            Task {
                preview = await makePreview()
                isPreparing = false
            }
        } label: {
            Label(settings.t("dryrun.button"), systemImage: "list.bullet.clipboard")
        }
        .disabled(isDisabled || isPreparing)
        .help(settings.t("dryrun.button_help"))
        .sheet(item: $preview) { DryRunSheet(preview: $0) }
    }
}

private struct DryRunSheet: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    let preview: CleanupPreview

    @State private var exportError: String?

    private var summary: String {
        let size = preview.reclaimableBytes.formattedFileSize
        return settings.language == .italian
            ? "\(preview.entries.count) elementi · \(size) recuperabili una volta svuotato il Cestino"
            : "\(preview.entries.count) items · \(size) reclaimable once the Trash is emptied"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(settings.t("dryrun.title")).font(Typography.headingSm)
                Text(settings.t("dryrun.subtitle")).foregroundStyle(Palette.inkMuted)
                if !preview.entries.isEmpty { Text(summary) }
                if preview.flushesDNS { Text(settings.t("dryrun.dns")) }
            }

            List {
                section(.deletePermanently, titleKey: "dryrun.permanent")
                section(.moveToTrash, titleKey: "dryrun.to_trash")
            }
            .panel()

            if let exportError {
                Text(exportError)
                    .font(Typography.bodySm)
                    .foregroundStyle(Palette.danger)
            }

            HStack {
                Button(settings.t("dryrun.export_csv")) { export(.csv) }
                Button(settings.t("dryrun.export_json")) { export(.json) }
                Spacer()
                Button(settings.t("dryrun.close")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding()
        .frame(minWidth: 640, minHeight: 460)
        .designSurface()
    }

    @ViewBuilder
    private func section(_ action: CleanupPreview.Action, titleKey: String) -> some View {
        let entries = preview.entries(for: action)
        if !entries.isEmpty {
            Section {
                ForEach(entries) { entry in
                    HStack {
                        AppOwnerIcon(path: entry.path, size: 20)

                        Text(entry.path.path)
                            .font(Typography.path)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        SizeBadge(bytes: entry.sizeBytes)
                    }
                }
            } header: {
                Text("\(settings.t(titleKey)) (\(entries.count))")
            }
        }
    }

    private func export(_ format: CleanupPreview.ExportFormat) {
        exportError = nil
        let panel = NSSavePanel()
        panel.allowedContentTypes = [format == .csv ? .commaSeparatedText : .json]
        panel.nameFieldStringValue = "DiskWand-\(settings.t("dryrun.title")).\(format.rawValue)"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let destination = panel.url else { return }
        do {
            try preview.exported(as: format).write(to: destination, options: .atomic)
        } catch {
            exportError = error.localizedDescription
        }
    }
}
