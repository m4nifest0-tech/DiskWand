import Foundation

/// Trova i dati voluminosi della sezione "Spazio Nascosto": backup di iPhone e iPad,
/// supporto dispositivi e simulatori di Xcode, cache dei gestori di pacchetti, macchine
/// virtuali di Docker e simili, archivi di Mail e Messaggi.
enum StorageScanner {
    struct ScanResult {
        var items: [StorageItem] = []
        var permissionIssues: [URL] = []
    }

    private struct Candidate: Sendable {
        let title: String
        let detail: String?
        let path: URL
        let group: StorageGroup
        let action: StorageItem.Action
    }

    /// Solo contenuti che il gestore di pacchetti può riscaricare. Le cache dentro
    /// `~/Library/Caches`, `~/.npm` e `~/.cache` sono già in Cache e File Temporanei.
    private static let developerCaches: [(title: String, path: String)] = [
        ("Gradle", ".gradle/caches"),
        ("Maven", ".m2/repository"),
        ("Cargo", ".cargo/registry"),
        ("pnpm", "Library/pnpm/store"),
        ("Yarn", ".yarn/berry/cache"),
        ("Bun", ".bun/install/cache"),
        ("NuGet", ".nuget/packages"),
        ("Dart / Flutter", ".pub-cache/hosted"),
        ("CocoaPods", ".cocoapods/repos")
    ]

    /// Contengono immagini, container e volumi con dati reali: solo segnalati.
    private static let containers: [(title: String, path: String)] = [
        ("Docker Desktop", "Library/Containers/com.docker.docker/Data/vms"),
        ("OrbStack", "Library/Group Containers/HUAQ24HBR6.dev.orbstack"),
        ("Colima", ".colima")
    ]

    /// Eliminare questi file a mano può corrompere gli archivi: solo segnalati.
    private static let messaging: [(title: String, path: String)] = [
        ("Mail", "Library/Mail"),
        ("storage.messages_title", "Library/Messages/Attachments")
    ]

    static func scan(
        includePersonal: Bool,
        excludedFolders: [URL] = [],
        home: URL = FileManager.default.homeDirectoryForCurrentUser,
        listSimulators: () async -> [SimulatorDevice]? = { await SimulatorService.list() }
    ) async -> ScanResult {
        var result = ScanResult()
        var candidates: [Candidate] = []

        if includePersonal {
            candidates += backupCandidates(home: home, issues: &result.permissionIssues)
            candidates += known(messaging, group: .messaging, action: .reportOnly, home: home)
        }
        candidates += deviceSupportCandidates(home: home)
        candidates += await simulatorCandidates(home: home, listSimulators: listSimulators)
        candidates += known(developerCaches, group: .developerCaches, action: .moveToTrash, home: home)
        candidates += known(containers, group: .containers, action: .reportOnly, home: home)
        candidates.removeAll { ExclusionMatcher.isExcluded($0.path, excludedFolders: excludedFolders) }

        let measured = (try? await BoundedConcurrency.map(candidates) { candidate -> (Candidate, Int64?) in
            // L'enumeratore restituisce 0 byte per una cartella non leggibile: senza
            // questo controllo un permesso mancante sembrerebbe una cartella vuota.
            guard (try? FileManager.default.contentsOfDirectory(atPath: candidate.path.path)) != nil else { return (candidate, nil) }
            return (candidate, try? FileSizeScanner.size(ofDirectory: candidate.path))
        }) ?? []

        for (candidate, size) in measured {
            guard let size else {
                result.permissionIssues.append(candidate.path)
                continue
            }
            guard size > 0 else { continue }
            result.items.append(StorageItem(
                title: candidate.title,
                detail: candidate.detail,
                path: candidate.path,
                group: candidate.group,
                sizeBytes: size,
                action: candidate.action
            ))
        }
        result.items.sort { $0.sizeBytes > $1.sizeBytes }
        return result
    }

    private static func known(_ entries: [(title: String, path: String)], group: StorageGroup, action: StorageItem.Action, home: URL) -> [Candidate] {
        entries.compactMap { title, relativePath in
            let path = home.appendingPathComponent(relativePath)
            guard FileManager.default.fileExists(atPath: path.path) else { return nil }
            return Candidate(title: title, detail: nil, path: path, group: group, action: action)
        }
    }

    // MARK: - Backup di iPhone e iPad

    private static func backupCandidates(home: URL, issues: inout [URL]) -> [Candidate] {
        let root = home.appendingPathComponent("Library/Application Support/MobileSync/Backup")
        guard FileManager.default.fileExists(atPath: root.path) else { return [] }
        guard (try? FileManager.default.contentsOfDirectory(atPath: root.path)) != nil else {
            issues.append(root)
            return []
        }
        return FileSizeScanner.topLevelEntries(of: root).filter(isDirectory).map { folder in
            let info = (try? Data(contentsOf: folder.appendingPathComponent("Info.plist"))).flatMap(parseBackupInfo)
            return Candidate(
                title: info?.deviceName ?? folder.lastPathComponent,
                detail: info?.detail,
                path: folder,
                group: .iosBackups,
                action: .moveToTrash
            )
        }
    }

    struct BackupInfo: Equatable {
        let deviceName: String?
        let osVersion: String?
        let date: Date?

        var detail: String? {
            let parts = [
                osVersion.map { "iOS/iPadOS \($0)" },
                date.map { DateFormatter.localizedString(from: $0, dateStyle: .medium, timeStyle: .short) }
            ].compactMap { $0 }
            return parts.isEmpty ? nil : parts.joined(separator: " · ")
        }
    }

    static func parseBackupInfo(_ data: Data) -> BackupInfo? {
        guard let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] else { return nil }
        return BackupInfo(
            deviceName: plist["Device Name"] as? String,
            osVersion: plist["Product Version"] as? String,
            date: plist["Last Backup Date"] as? Date
        )
    }

    // MARK: - Xcode

    /// `iOS DeviceSupport`, `watchOS DeviceSupport`…: simboli copiati da ogni dispositivo
    /// collegato, uno per versione di sistema. Xcode li ricrea al collegamento successivo.
    private static func deviceSupportCandidates(home: URL) -> [Candidate] {
        let xcode = home.appendingPathComponent("Library/Developer/Xcode")
        return FileSizeScanner.topLevelEntries(of: xcode)
            .filter { $0.lastPathComponent.hasSuffix(" DeviceSupport") }
            .flatMap { platform in
                FileSizeScanner.topLevelEntries(of: platform).filter(isDirectory).map {
                    Candidate(
                        title: $0.lastPathComponent,
                        detail: platform.lastPathComponent,
                        path: $0,
                        group: .deviceSupport,
                        action: .moveToTrash
                    )
                }
            }
    }

    private static func simulatorCandidates(home: URL, listSimulators: () async -> [SimulatorDevice]?) async -> [Candidate] {
        let devices = home.appendingPathComponent("Library/Developer/CoreSimulator/Devices")
        guard FileManager.default.fileExists(atPath: devices.path) else { return [] }
        guard let simulators = await listSimulators() else {
            return [Candidate(title: "CoreSimulator", detail: nil, path: devices, group: .simulators, action: .reportOnly)]
        }
        return simulators.compactMap { simulator in
            let path = devices.appendingPathComponent(simulator.udid)
            guard FileManager.default.fileExists(atPath: path.path) else { return nil }
            return Candidate(
                title: simulator.name,
                detail: simulator.isAvailable ? simulator.runtime : "\(simulator.runtime) ⚠︎",
                path: path,
                group: .simulators,
                // Un simulatore avviato va prima chiuso: qui è solo mostrato.
                action: simulator.isShutdown ? .deleteSimulator(udid: simulator.udid) : .reportOnly
            )
        }
    }

    private static func isDirectory(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
    }
}

/// Esegue l'azione prevista per ogni elemento scelto. Quelli di sola segnalazione sono
/// ignorati anche se arrivassero fin qui.
enum StorageCleaner {
    enum CleanError: LocalizedError {
        case simulatorNotDeleted

        var errorDescription: String? {
            Localization.string("storage.simulator_failed", language: AppLanguage.current)
        }
    }

    static func clean(
        _ items: [StorageItem],
        move: ([URL]) -> [TrashService.Failure] = { TrashService.moveToTrash($0) },
        deleteSimulator: (String) async -> Bool = { await SimulatorService.delete(udid: $0) }
    ) async -> TrashService.CleanResult {
        var result = TrashService.CleanResult()

        let toMove = items.filter { $0.action == .moveToTrash }
        result.failures = move(toMove.map(\.path))
        let failedPaths = Set(result.failures.map(\.path))
        result.freedBytes = toMove.filter { !failedPaths.contains($0.path) }.reduce(0) { $0 + $1.sizeBytes }

        for item in items {
            guard case .deleteSimulator(let udid) = item.action else { continue }
            if await deleteSimulator(udid) {
                result.freedBytes += item.sizeBytes
            } else {
                result.failures.append(TrashService.Failure(path: item.path, underlyingError: CleanError.simulatorNotDeleted))
            }
        }
        return result
    }
}
