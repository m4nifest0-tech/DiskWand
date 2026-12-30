import Foundation

/// Trova i residui che non stanno in un percorso fisso: preferenze ByHost, contenitori di
/// gruppo, servizi launchd, strumenti con privilegi e file in `/Library`.
///
/// Le cartelle radice sono parametri per poter provare tutto su cartelle temporanee.
struct LeftoverFinder {
    struct Candidate: Hashable {
        let path: URL
        let confidence: LeftoverConfidence
    }

    /// Ciò che identifica l'app, letto dal bundle prima di rimuoverlo.
    struct Identity {
        var bundleIdentifier: String?
        var appName: String
        var bundleURL: URL
        /// Etichette dichiarate in `SMPrivilegedExecutables` (strumenti con privilegi).
        var helperLabels: [String] = []
        /// Gruppi dichiarati nei permessi della firma.
        var appGroups: [String] = []
    }

    var home: URL = FileManager.default.homeDirectoryForCurrentUser
    var systemLibrary = URL(fileURLWithPath: "/Library")

    private var userLibrary: URL { home.appendingPathComponent("Library") }
    private var privilegedHelpers: URL { systemLibrary.appendingPathComponent("PrivilegedHelperTools") }

    /// Un nome letto da un bundle finisce in un percorso da eliminare: "" indicherebbe
    /// l'intera cartella (es. tutta `Caches`), ".." o "/" una cartella diversa.
    static func isSafeComponent(_ name: String) -> Bool {
        !name.isEmpty && !name.hasPrefix(".") && !name.contains("/") && !name.contains("\0")
            && !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// - Parameter otherBundleIdentifiers: identificatori delle altre app installate, per
    ///   non attribuire a questa app ciò che appartiene a loro.
    func candidates(for identity: Identity, otherBundleIdentifiers: Set<String>) -> [Candidate] {
        var found = UninstallerService.candidatePaths(
            bundleIdentifier: identity.bundleIdentifier,
            appName: identity.appName,
            home: home
        ).map { Candidate(path: $0, confidence: .exact) }

        if let id = identity.bundleIdentifier, Self.isSafeComponent(id) {
            found += byHostPreferences(id).map { Candidate(path: $0, confidence: .exact) }
            // Le app Apple condividono contenitori e servizi con il sistema.
            if !id.lowercased().hasPrefix("com.apple.") {
                found += groupContainers(id, declared: identity.appGroups)
                found += systemFiles(id, appName: identity.appName)
                found += launchdFiles(id, identity: identity, otherBundleIdentifiers: otherBundleIdentifiers)
            }
        }
        return Self.deduplicated(found)
    }

    /// Lo stesso file può comparire con più criteri: vale il più prudente. Il confronto
    /// ignora le maiuscole, come il filesystem predefinito di macOS.
    static func deduplicated(_ candidates: [Candidate]) -> [Candidate] {
        var indexes: [String: Int] = [:]
        var result: [Candidate] = []
        for candidate in candidates {
            let key = candidate.path.standardizedFileURL.path.lowercased()
            if let index = indexes[key] {
                if result[index].confidence.isPreselected { result[index] = candidate }
            } else {
                indexes[key] = result.count
                result.append(candidate)
            }
        }
        return result
    }

    // MARK: - Libreria dell'utente

    /// `Preferences/ByHost/<identificatore>.<UUID hardware>.plist`. La parte centrale deve
    /// essere proprio un UUID (o un MAC address, nei vecchi file): altrimenti
    /// "com.foo.app" corrisponderebbe anche ai file di "com.foo.app.helper".
    private func byHostPreferences(_ id: String) -> [URL] {
        entries(of: userLibrary.appendingPathComponent("Preferences/ByHost")).filter {
            Self.isByHostPreference($0.lastPathComponent, bundleIdentifier: id)
        }
    }

    static func isByHostPreference(_ fileName: String, bundleIdentifier: String) -> Bool {
        let prefix = bundleIdentifier + "."
        guard fileName.hasPrefix(prefix), fileName.hasSuffix(".plist") else { return false }
        let host = String(fileName.dropFirst(prefix.count).dropLast(".plist".count))
        return UUID(uuidString: host) != nil || (host.count == 12 && host.allSatisfy(\.isHexDigit))
    }

    private func groupContainers(_ id: String, declared: [String]) -> [Candidate] {
        ["Group Containers", "Application Scripts"].flatMap { folder in
            entries(of: userLibrary.appendingPathComponent(folder))
                .filter { entry in
                    let name = entry.lastPathComponent
                    // In "Application Scripts" la cartella dell'app è già tra i percorsi noti.
                    return name != id && (declared.contains(name) || Self.isGroup(name, of: id))
                }
                .map { Candidate(path: $0, confidence: .shared) }
        }
    }

    /// `group.<identificatore>` oppure `<Team ID di 10 caratteri>.<identificatore>`.
    static func isGroup(_ name: String, of bundleIdentifier: String) -> Bool {
        if name == "group." + bundleIdentifier { return true }
        guard name.hasSuffix("." + bundleIdentifier) else { return false }
        let team = name.dropLast(bundleIdentifier.count + 1)
        return team.count == 10 && team.allSatisfy { $0.isASCII && ($0.isUppercase || $0.isNumber) }
    }

    // MARK: - /Library

    private func systemFiles(_ id: String, appName: String) -> [Candidate] {
        var paths = [
            "Application Support/\(id)", "Caches/\(id)", "Logs/\(id)", "Preferences/\(id).plist"
        ]
        if Self.isSafeComponent(appName) {
            paths += ["Application Support/\(appName)", "Logs/\(appName)"]
        }
        return paths.map { Candidate(path: systemLibrary.appendingPathComponent($0), confidence: .system) }
    }

    // MARK: - launchd

    private func launchdFiles(_ id: String, identity: Identity, otherBundleIdentifiers: Set<String>) -> [Candidate] {
        let folders = [
            (userLibrary.appendingPathComponent("LaunchAgents"), LeftoverConfidence.exact),
            (systemLibrary.appendingPathComponent("LaunchAgents"), .system),
            (systemLibrary.appendingPathComponent("LaunchDaemons"), .system)
        ]
        var found: [Candidate] = []

        for (folder, certain) in folders {
            for plist in entries(of: folder) where plist.pathExtension == "plist" {
                guard let job = LaunchdJob(contentsOf: plist) else { continue }
                let confidence: LeftoverConfidence
                if job.label == id || identity.helperLabels.contains(job.label) || job.runs(insideBundle: identity.bundleURL) {
                    confidence = certain
                } else if Self.belongs(job.label, to: id, otherBundleIdentifiers: otherBundleIdentifiers) {
                    confidence = .possible
                } else {
                    continue
                }
                found.append(Candidate(path: plist, confidence: confidence))
                // Lo strumento avviato dal servizio, se sta nella cartella dedicata.
                if let program = job.program.map(URL.init(fileURLWithPath:)),
                   program.deletingLastPathComponent().standardizedFileURL.path == privilegedHelpers.standardizedFileURL.path {
                    found.append(Candidate(path: program, confidence: confidence == .possible ? .possible : .system))
                }
            }
        }

        found += identity.helperLabels.filter(Self.isSafeComponent).map {
            Candidate(path: privilegedHelpers.appendingPathComponent($0), confidence: .system)
        }
        return found
    }

    /// Vero se `label` è un sotto-identificatore di `id` ("com.foo.app.updater" per
    /// "com.foo.app") e nessun'altra app installata lo rivendica con più precisione.
    static func belongs(_ label: String, to id: String, otherBundleIdentifiers: Set<String>) -> Bool {
        guard label.hasPrefix(id + ".") else { return false }
        return !otherBundleIdentifiers.contains { other in
            other.count > id.count && (label == other || label.hasPrefix(other + "."))
        }
    }

    private func entries(of folder: URL) -> [URL] {
        FileSizeScanner.topLevelEntries(of: folder)
    }

    // MARK: - Rete di sicurezza

    /// Vero solo se `path` è una voce diretta di una delle cartelle in cui si cercano i
    /// residui: mai una di quelle cartelle, né qualcosa altrove. Verificato di nuovo prima
    /// di ogni rimozione, indipendentemente da come il percorso è stato trovato.
    func isRemovable(_ path: URL) -> Bool {
        let path = path.standardizedFileURL
        guard Self.isSafeComponent(path.lastPathComponent) else { return false }
        let parent = path.deletingLastPathComponent().path

        let userFolders = [
            "Application Support", "Caches", "Logs", "Preferences", "Preferences/ByHost", "Saved Application State",
            "Containers", "Group Containers", "Application Scripts", "Cookies", "HTTPStorages", "WebKit", "LaunchAgents"
        ].map { userLibrary.appendingPathComponent($0) }
        let systemFolders = ([
            "Application Support", "Caches", "Logs", "Preferences"
        ] + PackageReceipts.libraryFolders).map { systemLibrary.appendingPathComponent($0) }

        // Il nome di una cartella contenitrice (es. "Preferences/ByHost") non è un residuo.
        let folders = Set((userFolders + systemFolders).map { $0.standardizedFileURL.path } + [PackageReceipts.localBin])
        return folders.contains(parent) && !folders.contains(path.path)
    }
}

/// I campi di un file launchd che servono per attribuirlo a un'app e per fermarlo.
struct LaunchdJob {
    let label: String
    let program: String?

    init?(contentsOf plist: URL) {
        guard let data = try? Data(contentsOf: plist),
              let contents = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any]
        else { return nil }
        label = (contents["Label"] as? String) ?? plist.deletingPathExtension().lastPathComponent
        program = (contents["Program"] as? String) ?? (contents["ProgramArguments"] as? [String])?.first
    }

    func runs(insideBundle bundle: URL) -> Bool {
        program?.hasPrefix(bundle.standardizedFileURL.path + "/") == true
    }
}
