import Foundation
import Testing
@testable import DiskWand

struct AppSettingsTests {
    private func freshDefaults() -> UserDefaults {
        let suiteName = "DiskWandTests.\(UUID().uuidString)"
        return UserDefaults(suiteName: suiteName)!
    }

    @Test func defaultsToEnglishSystemAppearanceAndBrandAccent() {
        let settings = AppSettings(defaults: freshDefaults())
        #expect(settings.language == .english)
        #expect(settings.colorSchemePreference == .system)
        #expect(settings.accentTheme == .m4nifest0)
        #expect(settings.hideDockIcon == false)
        #expect(settings.lowSpaceAlertEnabled)
        #expect(settings.lowSpaceThresholdGB == 20)
        #expect(settings.checksForAppUpdates)
    }

    @Test func personalDataIsOffUntilEnabled() {
        let defaults = freshDefaults()
        let settings = AppSettings(defaults: defaults)
        #expect(!settings.scanPersonalData)
        #expect(!settings.browserPrivacyEnabled)
        settings.browserPrivacyEnabled = true
        #expect(AppSettings(defaults: defaults).browserPrivacyEnabled)
        #expect(!AppSettings(defaults: defaults).scanPersonalData)
    }

    @Test func persistsChangesAcrossInstances() {
        let defaults = freshDefaults()
        let first = AppSettings(defaults: defaults)
        first.language = .italian
        first.colorSchemePreference = .dark
        first.accentTheme = .purple
        first.hideDockIcon = true
        first.lowSpaceAlertEnabled = false
        first.lowSpaceThresholdGB = 50
        first.checksForAppUpdates = false

        let second = AppSettings(defaults: defaults)
        #expect(second.language == .italian)
        #expect(second.colorSchemePreference == .dark)
        #expect(second.accentTheme == .purple)
        #expect(second.hideDockIcon == true)
        #expect(second.lowSpaceAlertEnabled == false)
        #expect(second.lowSpaceThresholdGB == 50)
        #expect(second.checksForAppUpdates == false)
    }

    @Test func tReflectsCurrentLanguage() {
        let settings = AppSettings(defaults: freshDefaults())
        settings.language = .italian
        #expect(settings.t("sidebar.cacheCleaner") == "Cache e File Temporanei")
        settings.language = .english
        #expect(settings.t("sidebar.cacheCleaner") == "Cache & Temp Files")
    }
}
