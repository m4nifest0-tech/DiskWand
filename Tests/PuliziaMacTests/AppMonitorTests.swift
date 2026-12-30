import Foundation
import Testing
@testable import PuliziaMac

@MainActor
struct AppMonitorTests {
    private let gigabyte: Int64 = 1_000_000_000

    private func freshDefaults() -> UserDefaults {
        UserDefaults(suiteName: "PuliziaMacTests.\(UUID().uuidString)")!
    }

    @Test func tracksLowSpaceOnlyWhenEnabled() {
        let defaults = freshDefaults()
        let settings = AppSettings(defaults: defaults)
        let monitor = AppMonitor(settings: settings, defaults: defaults, currentVersion: nil)

        monitor.evaluateFreeSpace(5 * gigabyte)
        #expect(monitor.isLowOnSpace)
        monitor.evaluateFreeSpace(500 * gigabyte)
        #expect(!monitor.isLowOnSpace)

        settings.lowSpaceAlertEnabled = false
        monitor.evaluateFreeSpace(5 * gigabyte)
        #expect(!monitor.isLowOnSpace)
    }

    @Test func proposesOnlyNewerVersionsAndNeverForAnUnknownOne() {
        let defaults = freshDefaults()
        defaults.set("1.8.0", forKey: "appUpdateLatestVersion")
        func update(from current: String?) -> AppVersion? {
            AppMonitor(settings: AppSettings(defaults: defaults), defaults: defaults, currentVersion: current.flatMap(AppVersion.init)).availableUpdate
        }
        #expect(update(from: "1.7.0") == AppVersion("1.8.0"))
        #expect(update(from: "1.8.0") == nil)
        #expect(update(from: "1.9.0") == nil)
        #expect(update(from: "1.0") == nil)
        #expect(update(from: nil) == nil)
    }

    @Test func checksForUpdatesOncePerDay() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        #expect(AppMonitor.isUpdateCheckDue(last: nil, now: now))
        #expect(!AppMonitor.isUpdateCheckDue(last: now.addingTimeInterval(-3_600), now: now))
        #expect(AppMonitor.isUpdateCheckDue(last: now.addingTimeInterval(-86_400), now: now))
        #expect(AppMonitor.isUpdateCheckDue(last: now.addingTimeInterval(60), now: now))
    }
}
