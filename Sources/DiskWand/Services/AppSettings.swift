import SwiftUI

/// Stato condiviso di lingua e tema, iniettato come `@EnvironmentObject` alla radice
/// dell'app: ogni view osserva questo oggetto, quindi cambiare lingua o tema aggiorna
/// tutta l'interfaccia immediatamente, senza riavviare l'app.
final class AppSettings: ObservableObject {
    @Published var language: AppLanguage {
        didSet { defaults.set(language.rawValue, forKey: Keys.language) }
    }
    @Published var colorSchemePreference: ColorSchemePreference {
        didSet { defaults.set(colorSchemePreference.rawValue, forKey: Keys.colorScheme) }
    }
    @Published var accentTheme: AccentTheme {
        didSet { defaults.set(accentTheme.rawValue, forKey: Keys.accentTheme) }
    }
    /// Se true, l'app non mostra l'icona nel Dock (resta accessibile solo dalla barra
    /// dei menù): utile per chi la vuole sempre presente ma discreta.
    @Published var hideDockIcon: Bool {
        didSet { defaults.set(hideDockIcon, forKey: Keys.hideDockIcon) }
    }

    /// Avviso quando lo spazio libero scende sotto `lowSpaceThresholdGB`.
    @Published var lowSpaceAlertEnabled: Bool {
        didSet { defaults.set(lowSpaceAlertEnabled, forKey: Keys.lowSpaceAlertEnabled) }
    }
    @Published var lowSpaceThresholdGB: Int {
        didSet { defaults.set(lowSpaceThresholdGB, forKey: Keys.lowSpaceThresholdGB) }
    }
    /// Controllo giornaliero delle nuove versioni di DiskWand su GitHub.
    @Published var checksForAppUpdates: Bool {
        didSet { defaults.set(checksForAppUpdates, forKey: Keys.checksForAppUpdates) }
    }
    /// Dati personali, disattivati di default: finché restano `false` i backup di iPhone,
    /// Mail e Messaggi (Spazio Nascosto) non vengono analizzati.
    @Published var scanPersonalData: Bool {
        didSet { defaults.set(scanPersonalData, forKey: Keys.scanPersonalData) }
    }
    /// Come sopra, per cronologia e cookie dei browser.
    @Published var browserPrivacyEnabled: Bool {
        didSet { defaults.set(browserPrivacyEnabled, forKey: Keys.browserPrivacy) }
    }

    private let defaults: UserDefaults

    private enum Keys {
        static let language = "appLanguage"
        static let colorScheme = "appColorScheme"
        static let accentTheme = "appAccentTheme"
        static let hideDockIcon = "appHideDockIcon"
        static let lowSpaceAlertEnabled = "lowSpaceAlertEnabled"
        static let lowSpaceThresholdGB = "lowSpaceThresholdGB"
        static let checksForAppUpdates = "appUpdateAutomaticCheck"
        static let scanPersonalData = "storageScanPersonalData"
        static let browserPrivacy = "browserPrivacyEnabled"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        language = defaults.string(forKey: Keys.language).flatMap(AppLanguage.init(rawValue:)) ?? AppLanguage.defaultLanguage
        colorSchemePreference = defaults.string(forKey: Keys.colorScheme).flatMap(ColorSchemePreference.init(rawValue:)) ?? .system
        accentTheme = defaults.string(forKey: Keys.accentTheme).flatMap(AccentTheme.init(rawValue:)) ?? .m4nifest0
        hideDockIcon = defaults.bool(forKey: Keys.hideDockIcon)
        lowSpaceAlertEnabled = defaults.object(forKey: Keys.lowSpaceAlertEnabled) as? Bool ?? true
        let threshold = defaults.integer(forKey: Keys.lowSpaceThresholdGB)
        lowSpaceThresholdGB = LowSpaceAlert.thresholdChoicesGB.contains(threshold) ? threshold : LowSpaceAlert.defaultThresholdGB
        checksForAppUpdates = defaults.object(forKey: Keys.checksForAppUpdates) as? Bool ?? true
        scanPersonalData = defaults.bool(forKey: Keys.scanPersonalData)
        browserPrivacyEnabled = defaults.bool(forKey: Keys.browserPrivacy)
    }

    func t(_ key: String) -> String {
        Localization.string(key, language: language)
    }
}
