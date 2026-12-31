import Foundation
import Testing
@testable import DiskWand

@MainActor
struct AppMonitorTests {
    private let gigabyte: Int64 = 1_000_000_000

    private func freshDefaults() -> UserDefaults {
        UserDefaults(suiteName: "DiskWandTests.\(UUID().uuidString)")!
    }

    @Test func tracksLowSpaceOnlyWhenEnabled() {
        let defaults = freshDefaults()
        let settings = AppSettings(defaults: defaults)
        let monitor = AppMonitor(settings: settings, defaults: defaults)

        monitor.evaluateFreeSpace(5 * gigabyte)
        #expect(monitor.isLowOnSpace)
        monitor.evaluateFreeSpace(500 * gigabyte)
        #expect(!monitor.isLowOnSpace)

        settings.lowSpaceAlertEnabled = false
        monitor.evaluateFreeSpace(5 * gigabyte)
        #expect(!monitor.isLowOnSpace)
    }
}
