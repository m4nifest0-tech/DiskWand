import Foundation

/// Cerca i file residui di un'app (preferenze, cache, application support, log, stato
/// salvato, container) in base al bundle identifier e al nome dell'app. Il confronto è
/// volutamente esatto (non fuzzy) per non rischiare di segnalare file di app diverse.
enum UninstallerService {
    /// Percorsi candidati (non ancora verificati) dove possono trovarsi i residui di
    /// un'app, dati bundle identifier, nome app e home directory dell'utente.
    /// Funzione pura, testabile senza toccare il filesystem reale.
    static func candidatePaths(bundleIdentifier: String?, appName: String, home: URL) -> [URL] {
        var paths: [URL] = []
        let library = home.appendingPathComponent("Library")

        // Un nome vuoto indicherebbe l'intera cartella (es. tutta `Caches`).
        if LeftoverFinder.isSafeComponent(appName) {
            paths.append(library.appendingPathComponent("Application Support/\(appName)"))
            paths.append(library.appendingPathComponent("Caches/\(appName)"))
            paths.append(library.appendingPathComponent("Logs/\(appName)"))
        }

        if let bundleIdentifier, LeftoverFinder.isSafeComponent(bundleIdentifier) {
            paths.append(library.appendingPathComponent("Application Support/\(bundleIdentifier)"))
            paths.append(library.appendingPathComponent("Caches/\(bundleIdentifier)"))
            paths.append(library.appendingPathComponent("Preferences/\(bundleIdentifier).plist"))
            paths.append(library.appendingPathComponent("Saved Application State/\(bundleIdentifier).savedState"))
            paths.append(library.appendingPathComponent("Containers/\(bundleIdentifier)"))
            paths.append(library.appendingPathComponent("HTTPStorages/\(bundleIdentifier)"))
            paths.append(library.appendingPathComponent("WebKit/\(bundleIdentifier)"))
            paths.append(library.appendingPathComponent("LaunchAgents/\(bundleIdentifier).plist"))
            paths.append(library.appendingPathComponent("Application Scripts/\(bundleIdentifier)"))
            paths.append(library.appendingPathComponent("Cookies/\(bundleIdentifier).binarycookies"))
            paths.append(library.appendingPathComponent("HTTPStorages/\(bundleIdentifier).binarycookies"))
        }

        return paths
    }

    /// Cerca i residui di `app`. `installedApps` serve a non attribuirle file di altre app
    /// e a riconoscere una seconda copia della stessa app, che userebbe gli stessi residui.
    static func candidate(for app: AppBundleInfo, installedApps: [AppBundleInfo]) async -> UninstallCandidate {
        let others = installedApps.filter { $0.bundleURL != app.bundleURL }
        let identity = LeftoverFinder.Identity(
            bundleIdentifier: app.bundleIdentifier,
            appName: app.name,
            bundleURL: app.bundleURL,
            helperLabels: privilegedHelperLabels(of: app.bundleURL),
            appGroups: await appGroups(of: app.bundleURL)
        )
        let finder = LeftoverFinder()
        var candidates = finder.candidates(for: identity, otherBundleIdentifiers: Set(others.compactMap(\.bundleIdentifier)))

        let receipts = await PackageReceipts.owners(of: app.bundleURL).filter { !$0.hasPrefix("com.apple.") }
        candidates += await PackageReceipts.relatedPaths(receipts: receipts, bundle: app.bundleURL)
            .map { LeftoverFinder.Candidate(path: $0, confidence: .receipt) }

        let removable = LeftoverFinder.deduplicated(candidates).filter { finder.isRemovable($0.path) }
        let leftovers = (try? await BoundedConcurrency.map(removable) { candidate -> LeftoverFile? in
            guard FileManager.default.fileExists(atPath: candidate.path.path) else { return nil }
            let size = (try? FileSizeScanner.size(of: candidate.path)) ?? 0
            return LeftoverFile(path: candidate.path, sizeBytes: size, confidence: candidate.confidence)
        }) ?? []

        return UninstallCandidate(
            app: app,
            leftovers: leftovers.compactMap { $0 }.sorted { ($0.sizeBytes, $1.path.path) > ($1.sizeBytes, $0.path.path) },
            receipts: receipts,
            hasOtherCopy: app.bundleIdentifier != nil && others.contains { $0.bundleIdentifier == app.bundleIdentifier }
        )
    }

    private static func privilegedHelperLabels(of bundle: URL) -> [String] {
        let info = Bundle(url: bundle)?.infoDictionary?["SMPrivilegedExecutables"] as? [String: Any]
        return info.map { Array($0.keys) } ?? []
    }

    private static func appGroups(of bundle: URL) async -> [String] {
        guard let output = await ProcessRunner.successfulOutput(
            "/usr/bin/codesign", ["-d", "--entitlements", "-", "--xml", bundle.path], timeout: 30
        ) else { return [] }
        return parseAppGroups(output)
    }

    static func parseAppGroups(_ entitlements: String) -> [String] {
        let data = Data(entitlements.trimmingCharacters(in: CharacterSet(charactersIn: "\0\n ")).utf8)
        let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any]
        return plist?["com.apple.security.application-groups"] as? [String] ?? []
    }

    enum UninstallError: LocalizedError {
        case notALeftover

        var errorDescription: String? {
            Localization.string("uninstall.not_a_leftover", language: AppLanguage.current)
        }
    }

    /// Ferma gli agenti dell'utente i cui file stanno per essere rimossi, e ritorna le
    /// righe che fermano i servizi di sistema, da eseguire come amministratore.
    private static func stopServices(definedBy paths: [URL]) async -> [String] {
        var daemonCommands: [String] = []
        for path in paths where path.pathExtension == "plist" {
            guard let job = LaunchdJob(contentsOf: path) else { continue }
            switch path.deletingLastPathComponent().lastPathComponent {
            case "LaunchAgents":
                _ = await ProcessRunner.successfulOutput("/bin/launchctl", ["bootout", "gui/\(getuid())/\(job.label)"], timeout: 30, cancellable: false)
            case "LaunchDaemons":
                // `|| true`: un servizio già fermo non deve bloccare la rimozione.
                daemonCommands.append("/bin/launchctl bootout \(ElevatedShell.shellQuoted("system/" + job.label)) || true")
            default:
                break
            }
        }
        return daemonCommands
    }

    struct Outcome {
        var failures: [TrashService.Failure] = []
        var passwordCancelled = false
        /// Vero se era stato chiesto di eliminare le ricevute e non è riuscito.
        var receiptsNotForgotten = false
    }

    /// Disinstalla l'app: sposta nel Cestino il bundle .app e tutti i residui indicati.
    ///
    /// Molte app del Mac App Store sono di proprietà di root (installate dal processo
    /// dell'App Store), quindi un semplice spostamento nel Cestino da un processo utente
    /// normale può fallire per permessi indipendentemente dal permesso "Gestione app".
    /// In quel caso ritentiamo con privilegi di amministratore solo i percorsi falliti.
    ///
    /// Le ricevute si eliminano solo se è stato rimosso tutto, e nello stesso script dei
    /// percorsi falliti: la password viene chiesta una volta sola.
    static func uninstall(
        _ candidate: UninstallCandidate,
        removingLeftovers leftoverPaths: [URL],
        forgettingReceipts receipts: [String] = []
    ) async -> Outcome {
        await Task.detached(priority: .userInitiated) {
            let finder = LeftoverFinder()
            let refused = leftoverPaths.filter { !finder.isRemovable($0) }
                .map { TrashService.Failure(path: $0, underlyingError: UninstallError.notALeftover) }
            let removable = leftoverPaths.filter(finder.isRemovable)
            let daemonStopCommands = await stopServices(definedBy: removable)

            let allPaths = [candidate.app.bundleURL] + removable
            let failures = refused + TrashService.moveToTrash(allPaths)
            guard !failures.isEmpty else {
                guard !receipts.isEmpty else { return Outcome() }
                let result = await ElevatedShell.run(PackageReceipts.forgetCommands(receipts), reason: .forgetReceipts)
                return Outcome(passwordCancelled: result.cancelled, receiptsNotForgotten: !result.success)
            }

            let permissionFailures = failures.filter {
                UniversalAppThinner.isPermissionError($0.underlyingError) && !ElevatedShell.isMovableWithoutPassword($0.path)
            }
            guard !permissionFailures.isEmpty else { return Outcome(failures: failures) }

            let trashDir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
            let inodes = permissionFailures.map { TrashLedger.inode(of: $0.path) }
            var scriptLines = ["mkdir -p \(ElevatedShell.shellQuoted(trashDir.path))"]
            scriptLines += daemonStopCommands
            var destinations: [URL] = []
            for failure in permissionFailures {
                let destination = TrashService.freeTrashURL(for: failure.path, avoiding: destinations, in: trashDir)
                destinations.append(destination)
                let quotedSource = ElevatedShell.shellQuoted(failure.path.path)
                let quotedDestination = ElevatedShell.shellQuoted(destination.path)
                scriptLines.append("mv -n \(quotedSource) \(quotedDestination)")
            }

            let forgetsReceipts = !receipts.isEmpty && permissionFailures.count == failures.count
            if forgetsReceipts {
                scriptLines += forgetReceiptsLines(receipts, afterRemoving: permissionFailures.map(\.path))
            }

            let result = await ElevatedShell.run(scriptLines, reason: .uninstall)
            // Conta ciò che è successo sul disco, non l'esito dello script: se si interrompe
            // a metà, i primi elementi sono già nel Cestino.
            let moved = permissionFailures.indices.filter {
                RestoreService.presence(of: permissionFailures[$0].path) == .missing
            }
            // Lo spostamento via `mv` non passa da `TrashService`: lo registriamo qui,
            // altrimenti lo svuotamento conterebbe di nuovo lo stesso spazio e non sarebbe
            // possibile il ripristino.
            TrashLedger.shared.record(moved.compactMap { index in
                inodes[index].map {
                    TrashRecord(trashedURL: destinations[index], inode: $0, originalURL: permissionFailures[index].path)
                }
            })
            let movedPaths = Set(moved.map { permissionFailures[$0].path })
            return Outcome(
                failures: failures.filter { !movedPaths.contains($0.path) },
                passwordCancelled: result.cancelled,
                receiptsNotForgotten: forgetsReceipts && !result.success
            )
        }.value
    }

    /// `mv -n` può non spostare nulla senza dare errore: prima di eliminare le ricevute, non
    /// recuperabili, lo script controlla che ogni percorso sia davvero sparito.
    static func forgetReceiptsLines(_ receipts: [String], afterRemoving paths: [URL]) -> [String] {
        paths.map {
            let path = ElevatedShell.shellQuoted($0.path)
            return "if [ -e \(path) ] || [ -L \(path) ]; then exit 1; fi"
        } + PackageReceipts.forgetCommands(receipts)
    }
}
