import Foundation

/// Cronologia o cookie di un profilo di un browser. I database SQLite hanno file
/// d'appoggio (`-wal`, `-shm`, `-journal`) che vanno spostati insieme al principale.
struct BrowserPrivacyItem: Identifiable, Hashable {
    enum Kind: String, CaseIterable {
        case history
        case cookies

        var titleKey: String { "browser.privacy.\(rawValue)" }
    }

    struct File: Hashable {
        let url: URL
        let sizeBytes: Int64
    }

    var id: URL { database.url }
    let browserName: String
    let bundleIdentifier: String
    /// `nil` se il browser ha un solo profilo predefinito.
    let profile: String?
    let kind: Kind
    let database: File
    let sidecars: [File]

    var sizeBytes: Int64 { sidecars.reduce(database.sizeBytes) { $0 + $1.sizeBytes } }
}

/// Trova cronologia e cookie dei browser. Va chiamato solo se l'utente ha attivato la
/// privacy del browser: è disattivata di default. Password, preferiti, segnalibri e
/// schede aperte non vengono mai cercati.
///
/// La cronologia di Firefox è esclusa di proposito: sta in `places.sqlite` insieme ai
/// segnalibri, quindi spostare il file eliminerebbe anche quelli.
enum BrowserPrivacyScanner {
    struct ScanResult {
        var items: [BrowserPrivacyItem] = []
        var permissionIssues: Int = 0
    }

    private static let chromiumBrowsers: [(name: String, bundleIdentifier: String, path: String)] = [
        ("Google Chrome", "com.google.Chrome", "Google/Chrome"),
        ("Brave", "com.brave.Browser", "BraveSoftware/Brave-Browser"),
        ("Microsoft Edge", "com.microsoft.edgemac", "Microsoft Edge")
    ]

    static func scan(
        excludedFolders: [URL] = [],
        home: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> ScanResult {
        var result = ScanResult()
        let library = home.appendingPathComponent("Library")
        let support = library.appendingPathComponent("Application Support")

        func add(_ database: URL, _ name: String, _ bundleIdentifier: String, _ profile: String?, _ kind: BrowserPrivacyItem.Kind) {
            guard !ExclusionMatcher.isExcluded(database, excludedFolders: excludedFolders),
                  let main = file(at: database) else { return }
            result.items.append(BrowserPrivacyItem(
                browserName: name,
                bundleIdentifier: bundleIdentifier,
                profile: profile,
                kind: kind,
                database: main,
                sidecars: ["-wal", "-shm", "-journal"].compactMap { file(at: URL(fileURLWithPath: database.path + $0)) }
            ))
        }

        // Una cartella che esiste ma non è leggibile viene segnalata, non trattata come vuota.
        func folders(in directory: URL) -> [URL] {
            guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
            guard (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) != nil else {
                result.permissionIssues += 1
                return []
            }
            return FileSizeScanner.topLevelEntries(of: directory).sorted { $0.lastPathComponent < $1.lastPathComponent }
        }

        // Safari: i profili (macOS 14 e successivi) hanno una cronologia ciascuno.
        let safariData = library.appendingPathComponent("Containers/com.apple.Safari/Data/Library")
        _ = folders(in: library.appendingPathComponent("Safari"))
        add(library.appendingPathComponent("Safari/History.db"), "Safari", "com.apple.Safari", nil, .history)
        for profile in folders(in: safariData.appendingPathComponent("Safari/Profiles")) {
            let label = String(profile.lastPathComponent.prefix(8))
            add(profile.appendingPathComponent("History.db"), "Safari", "com.apple.Safari", label, .history)
        }
        add(safariData.appendingPathComponent("Cookies/Cookies.binarycookies"), "Safari", "com.apple.Safari", nil, .cookies)

        for browser in chromiumBrowsers {
            for profile in folders(in: support.appendingPathComponent(browser.path)) where isChromiumProfile(profile.lastPathComponent) {
                let label = profile.lastPathComponent
                add(profile.appendingPathComponent("History"), browser.name, browser.bundleIdentifier, label, .history)
                // Il percorso dei cookie dipende dalla versione di Chromium.
                add(profile.appendingPathComponent("Network/Cookies"), browser.name, browser.bundleIdentifier, label, .cookies)
                add(profile.appendingPathComponent("Cookies"), browser.name, browser.bundleIdentifier, label, .cookies)
            }
        }

        for profile in folders(in: support.appendingPathComponent("Firefox/Profiles")) {
            add(profile.appendingPathComponent("cookies.sqlite"), "Firefox", "org.mozilla.firefox", profile.lastPathComponent, .cookies)
        }
        return result
    }

    static func isChromiumProfile(_ folderName: String) -> Bool {
        folderName == "Default" || folderName == "Guest Profile" || folderName.hasPrefix("Profile ")
    }

    private static func file(at url: URL) -> BrowserPrivacyItem.File? {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), !isDirectory.boolValue else { return nil }
        return BrowserPrivacyItem.File(url: url, sizeBytes: (try? FileSizeScanner.size(ofFile: url)) ?? 0)
    }
}

enum BrowserPrivacyCleaner {
    enum CleanError: LocalizedError {
        case browserRunning(String)

        var errorDescription: String? {
            switch self {
            case .browserRunning(let name):
                return AppLanguage.current == .italian ? "\(name) è aperto: chiudilo e riprova." : "\(name) is open: quit it and try again."
            }
        }
    }

    /// Sposta nel Cestino gli elementi scelti. `isRunning` viene verificato di nuovo qui,
    /// non solo nell'interfaccia: spostare un database aperto lo può corrompere, e il
    /// browser continuerebbe comunque a scriverci.
    static func clean(
        _ items: [BrowserPrivacyItem],
        isRunning: (_ bundleIdentifier: String) -> Bool,
        move: ([URL]) -> [TrashService.Failure] = { TrashService.moveToTrash($0) }
    ) -> TrashService.CleanResult {
        var result = TrashService.CleanResult()
        for item in items {
            guard !isRunning(item.bundleIdentifier) else {
                result.failures.append(TrashService.Failure(path: item.database.url, underlyingError: CleanError.browserRunning(item.browserName)))
                continue
            }
            // Se il database resta al suo posto devono restarci anche i file d'appoggio:
            // il `-wal` può contenere dati non ancora scritti nel principale.
            let databaseFailures = move([item.database.url])
            guard databaseFailures.isEmpty else {
                result.failures += databaseFailures
                continue
            }
            let sidecarFailures = move(item.sidecars.map(\.url))
            let failed = Set(sidecarFailures.map(\.path))
            result.failures += sidecarFailures
            result.freedBytes += item.database.sizeBytes
            result.freedBytes += item.sidecars.filter { !failed.contains($0.url) }.reduce(0) { $0 + $1.sizeBytes }
        }
        return result
    }
}
