import SwiftUI
import AppKit

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var exclusions: ExclusionStore
    @EnvironmentObject private var monitor: AppMonitor
    @EnvironmentObject private var updater: AppUpdater

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.space5) {
                SettingsSection(settings.t("settings.language_header")) {
                    Picker(settings.t("settings.language_header"), selection: $settings.language) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(language.displayName).tag(language)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }

                SettingsSection(settings.t("settings.appearance_header")) {
                    Picker(settings.t("settings.appearance_header"), selection: $settings.colorSchemePreference) {
                        Text(settings.t("settings.appearance_system")).tag(ColorSchemePreference.system)
                        Text(settings.t("settings.appearance_light")).tag(ColorSchemePreference.light)
                        Text(settings.t("settings.appearance_dark")).tag(ColorSchemePreference.dark)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }

                SettingsSection(settings.t("settings.accent_header")) {
                    accentColorGrid
                }

                SettingsSection(settings.t("settings.permissions_header")) {
                    PermissionsSettings()
                }

                SettingsSection(settings.t("settings.exclusions_header")) {
                    exclusionsList
                }

                SettingsSection(settings.t("settings.menubar_header")) {
                    Toggle(settings.t("settings.hide_dock_icon"), isOn: $settings.hideDockIcon)
                    Text(settings.t("settings.hide_dock_icon_hint"))
                        .font(Typography.caption)
                        .foregroundStyle(Palette.inkMuted)
                }

                SettingsSection(settings.t("settings.notices_header")) {
                    Toggle(settings.t("settings.low_space_alert"), isOn: $settings.lowSpaceAlertEnabled)
                    Picker(settings.t("settings.low_space_threshold"), selection: $settings.lowSpaceThresholdGB) {
                        ForEach(LowSpaceAlert.thresholdChoicesGB, id: \.self) { gigabytes in
                            Text("\(gigabytes) GB").tag(gigabytes)
                        }
                    }
                    .disabled(!settings.lowSpaceAlertEnabled)
                    Text(settings.t("settings.low_space_hint"))
                        .font(Typography.caption)
                        .foregroundStyle(Palette.inkMuted)
                }

                SettingsSection(settings.t("settings.app_updates_header")) {
                    Toggle(settings.t("settings.check_app_updates"), isOn: $updater.checksAutomatically)
                        .disabled(!updater.isSupported)
                    Toggle(settings.t("settings.install_app_updates"), isOn: $updater.installsAutomatically)
                        .disabled(!updater.isSupported || !updater.checksAutomatically)
                    Text(settings.t("settings.check_app_updates_hint"))
                        .font(Typography.caption)
                        .foregroundStyle(Palette.inkMuted)
                }
            }
            .toggleStyle(TrailingSwitchStyle())
            .labeledContentStyle(.row)
            .frame(maxWidth: 720)
            .padding(Spacing.space5)
            .frame(maxWidth: .infinity)
        }
        .onChange(of: settings.lowSpaceAlertEnabled) { monitor.checkFreeSpace() }
        .onChange(of: settings.lowSpaceThresholdGB) { monitor.checkFreeSpace() }
        .navigationTitle(settings.t(AppSection.settings.titleKey))
    }

    private var exclusionsList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(settings.t("settings.exclusions_explanation"))
                .font(Typography.caption)
                .foregroundStyle(Palette.inkMuted)

            if exclusions.excludedFolders.isEmpty {
                Text(settings.t("settings.exclusions_empty"))
                    .font(Typography.bodySm)
                    .foregroundStyle(Palette.inkMuted)
            } else {
                ForEach(exclusions.excludedFolders, id: \.self) { folder in
                    HStack {
                        Image(systemName: "folder")
                            .foregroundStyle(Palette.inkMuted)
                        Text(folder.path)
                            .font(Typography.path)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        Button {
                            exclusions.remove(folder)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }

            Button {
                addExcludedFolder()
            } label: {
                Label(settings.t("dup.add_folder"), systemImage: "plus")
            }
        }
    }

    private func addExcludedFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            exclusions.add(url)
        }
    }

    private var accentColorGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 16) {
            ForEach(AccentTheme.allCases) { theme in
                accentSwatch(theme)
            }
        }
        .padding(.vertical, 4)
    }

    private func accentSwatch(_ theme: AccentTheme) -> some View {
        let isSelected = settings.accentTheme == theme
        return Button {
            settings.accentTheme = theme
        } label: {
            VStack(spacing: 6) {
                Circle()
                    .fill(theme.color)
                    .frame(width: 32, height: 32)
                    .overlay(
                        Circle()
                            .strokeBorder(Color.primary, lineWidth: isSelected ? 2 : 0)
                            .padding(-3)
                    )
                    .overlay {
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(.caption.bold())
                                .foregroundStyle(theme.onColor)
                        }
                    }
                Text(settings.t(theme.displayNameKey))
                    .font(Typography.caption)
                    .foregroundStyle(Palette.inkMuted)
            }
        }
        .buttonStyle(.plain)
    }
}

private struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.space2) {
            Text(title)
                .font(Typography.headingXs)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: Spacing.space3) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }
}

/// Etichetta a sinistra e interruttore a destra, come nelle Impostazioni di Sistema.
private struct TrailingSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        LabeledContent {
            Toggle(configuration)
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
        } label: {
            configuration.label
        }
        .labeledContentStyle(.row)
    }
}

/// Fuori da un `Form`, `LabeledContent` affianca etichetta e valore senza allinearli ai bordi.
struct RowLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Spacer()
            configuration.content
        }
    }
}

extension LabeledContentStyle where Self == RowLabeledContentStyle {
    static var row: RowLabeledContentStyle { RowLabeledContentStyle() }
}
