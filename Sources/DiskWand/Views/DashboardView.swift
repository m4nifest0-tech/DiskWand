import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var stats: StatsStore
    @Binding var selection: AppSection?

    @State private var disk: DiskOverview?
    @State private var system: SystemInfo?
    @State private var reportPreviewURL: URL?
    @State private var showReportPreview = false
    @State private var exportBanner: String?

    /// Le sezioni più usate: le altre sono nella sidebar, sempre visibile.
    static let quickAccess: [(section: AppSection, hintKey: String)] = [
        (.smartClean, "dashboard.hint.smartClean"),
        (.diskExplorer, "dashboard.hint.diskExplorer"),
        (.duplicateFinder, "dashboard.hint.duplicateFinder"),
        (.uninstaller, "dashboard.hint.uninstaller"),
        (.storage, "dashboard.hint.storage"),
        (.updateManager, "dashboard.hint.updateManager")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.space4) {
                if let exportBanner {
                    exportBannerView(exportBanner)
                }
                NoticeBanners(selection: $selection)
                FullDiskAccessReminder()
                HStack(spacing: Spacing.space3) {
                    diskUsageCard
                    freedSpaceCard
                }
                .fixedSize(horizontal: false, vertical: true)
                quickAccessGrid
                systemInfoCard
            }
            .padding()
        }
        .navigationTitle(settings.t(AppSection.dashboard.titleKey))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: exportReport) {
                    Label(settings.t("dashboard.export_button"), systemImage: "square.and.arrow.up")
                }
                .help(settings.t("dashboard.export_button"))
            }
        }
        .onAppear {
            disk = DiskOverview.current()
            system = SystemInfoProvider.current()
        }
        .sheet(isPresented: $showReportPreview) {
            if let reportPreviewURL {
                ReportPreviewSheet(tempURL: reportPreviewURL) { _ in
                    exportBanner = settings.t("report.export_success")
                    Task {
                        try? await Task.sleep(for: .seconds(4))
                        exportBanner = nil
                    }
                }
            }
        }
    }

    private func exportBannerView(_ message: String) -> some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Palette.success)
            Text(message)
            Spacer()
            Button {
                exportBanner = nil
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.borderless)
        }
        .banner(Palette.success)
    }

    private func exportReport() {
        if let url = ReportExporter.renderTempPDF(disk: disk, totalFreed: stats.totalBytesFreed, language: settings.language) {
            reportPreviewURL = url
            showReportPreview = true
        }
    }

    @ViewBuilder
    private var diskUsageCard: some View {
        if let disk {
            HStack(spacing: Spacing.space6) {
                diskUsageGauge(disk)

                VStack(alignment: .leading, spacing: 2) {
                    Text(settings.t("dashboard.free_space"))
                        .foregroundStyle(Palette.inkMuted)
                    Text(disk.freeBytes.formattedFileSize)
                        .font(Typography.display)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(usageText(disk))
                        .font(Typography.bodySm)
                        .foregroundStyle(Palette.inkMuted)
                    Button {
                        selection = .smartClean
                    } label: {
                        Label(settings.t("dashboard.start_clean"), systemImage: "wand.and.sparkles")
                    }
                    .buttonStyle(PrimaryButtonStyle(accent: settings.accentTheme))
                    .controlSize(.large)
                    .padding(.top, Spacing.space3)
                }

                Spacer(minLength: 0)
            }
            .frame(maxHeight: .infinity)
            .card(padding: Spacing.space5)
        }
    }

    private func usageText(_ disk: DiskOverview) -> String {
        settings.language == .italian
            ? "\(disk.usedBytes.formattedFileSize) usati su \(disk.totalBytes.formattedFileSize)"
            : "\(disk.usedBytes.formattedFileSize) used of \(disk.totalBytes.formattedFileSize)"
    }

    private func diskUsageGauge(_ disk: DiskOverview) -> some View {
        ZStack {
            Circle()
                .stroke(Palette.surface2, lineWidth: 18)
            Circle()
                .trim(from: 0, to: max(disk.usedFraction, 0.015))
                .stroke(settings.accentTheme.color, style: StrokeStyle(lineWidth: 18, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(Int((disk.usedFraction * 100).rounded()))%")
                    .font(.system(size: 32, weight: .bold))
                    .monospacedDigit()
                Text(settings.t("dashboard.used"))
                    .font(Typography.bodySm)
                    .foregroundStyle(Palette.inkMuted)
            }
        }
        // Il tratto sporge di metà del suo spessore.
        .padding(9)
        .frame(width: 168, height: 168)
        .animation(.easeInOut(duration: 0.4), value: disk.usedFraction)
        .accessibilityElement(children: .combine)
    }

    private var freedSpaceCard: some View {
        VStack(alignment: .leading, spacing: 2) {
            iconCircle("sparkles", size: 40)
            Spacer(minLength: Spacing.space4)
            Text(stats.totalBytesFreed.formattedFileSize)
                .font(.system(size: 28, weight: .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(settings.t("dashboard.total_freed"))
                .font(Typography.bodySm)
                .foregroundStyle(Palette.inkMuted)
        }
        .frame(width: 190, alignment: .leading)
        .frame(maxHeight: .infinity)
        .card(padding: Spacing.space5)
    }

    private func iconCircle(_ systemImage: String, size: CGFloat) -> some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.45))
            .foregroundStyle(settings.accentTheme.color)
            .frame(width: size, height: size)
            .background(settings.accentTheme.color.opacity(0.16), in: Circle())
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var systemInfoCard: some View {
        if let system {
            VStack(alignment: .leading, spacing: Spacing.space2) {
                Text(settings.t("dashboard.system_info"))
                    .font(Typography.headingSm)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.space4, alignment: .topLeading), count: 3), alignment: .leading, spacing: Spacing.space4) {
                    systemInfoRow(icon: "cpu", title: settings.t("dashboard.processor"), value: processorSummary(system))
                    systemInfoRow(icon: "memorychip", title: settings.t("dashboard.memory"), value: system.memoryBytes.formattedMemorySize)
                    if let batteryPercentage = system.batteryPercentage {
                        systemInfoRow(icon: batteryIcon(percentage: batteryPercentage, isCharging: system.isCharging), title: settings.t("dashboard.battery"), value: batterySummary(percentage: batteryPercentage, isCharging: system.isCharging))
                    }
                    systemInfoRow(icon: "desktopcomputer", title: system.computerName, value: system.modelIdentifier)
                    systemInfoRow(icon: "macwindow", title: "macOS", value: system.macOSVersion)
                    systemInfoRow(icon: "wifi", title: settings.t("dashboard.network"), value: system.networkDescription ?? settings.t("dashboard.network_unavailable"))
                }
                .card()
            }
        }
    }

    private func systemInfoRow(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(settings.accentTheme.color)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                // Una riga sola: un nome lungo sfalserebbe le altre colonne.
                Text(title)
                    .font(Typography.caption)
                    .foregroundStyle(Palette.inkMuted)
                Text(value)
                    .font(Typography.value)
            }
            .lineLimit(1)
            .truncationMode(.middle)
            .help(value)
        }
    }

    private func processorSummary(_ system: SystemInfo) -> String {
        guard system.performanceCores > 0, system.efficiencyCores > 0 else {
            return "\(system.processorName) · \(system.totalCores) core"
        }
        let performanceLabel = settings.t("dashboard.cores_performance")
        let efficiencyLabel = settings.t("dashboard.cores_efficiency")
        return "\(system.processorName) · \(system.performanceCores) \(performanceLabel) + \(system.efficiencyCores) \(efficiencyLabel)"
    }

    private func batterySummary(percentage: Int, isCharging: Bool) -> String {
        isCharging ? "\(percentage)% · \(settings.t("dashboard.battery_charging"))" : "\(percentage)%"
    }

    private func batteryIcon(percentage: Int, isCharging: Bool) -> String {
        if isCharging { return "battery.100.bolt" }
        switch percentage {
        case ..<25: return "battery.25"
        case ..<50: return "battery.50"
        case ..<75: return "battery.75"
        default: return "battery.100"
        }
    }

    private var quickAccessGrid: some View {
        VStack(alignment: .leading, spacing: Spacing.space2) {
            Text(settings.t("dashboard.quick_access"))
                .font(Typography.headingSm)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.space3), count: 3), spacing: Spacing.space3) {
                ForEach(Self.quickAccess, id: \.section) { item in
                    Button {
                        selection = item.section
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            iconCircle(item.section.systemImage, size: 34)
                                .padding(.bottom, Spacing.space2)
                            Text(settings.t(item.section.titleKey))
                                .fontWeight(.semibold)
                            Text(settings.t(item.hintKey))
                                .font(Typography.caption)
                                .foregroundStyle(Palette.inkMuted)
                        }
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card()
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
