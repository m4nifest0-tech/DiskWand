import Foundation

/// Usa le ricevute di macOS (`pkgutil`) per trovare ciò che un pacchetto .pkg ha
/// installato oltre all'app. Una ricevuta elenca anche cartelle condivise, quindi si
/// propongono solo voci dirette di poche cartelle note, mai preselezionate, ed escluse
/// se le rivendica anche un altro pacchetto.
enum PackageReceipts {
    static let libraryFolders = [
        "Application Support", "LaunchAgents", "LaunchDaemons", "PrivilegedHelperTools",
        "PreferencePanes", "Internet Plug-Ins", "QuickLook"
    ]
    static let localBin = "/usr/local/bin"

    /// Oltre questo numero il pacchetto non è quello di una singola app.
    private static let maximumEntries = 40

    /// Identificatori dei pacchetti che hanno installato `path`.
    static func owners(of path: URL) async -> [String] {
        guard let output = await pkgutil(["--file-info", path.path]) else { return [] }
        return parseOwners(output)
    }

    /// Voci installate da `receipts` fuori dal bundle dell'app, e ancora presenti.
    static func relatedPaths(receipts: [String], bundle: URL) async -> [URL] {
        var paths: Set<URL> = []
        for receipt in receipts where !receipt.hasPrefix("com.apple.") {
            guard let info = await pkgutil(["--pkg-info", receipt]),
                  let files = await pkgutil(["--only-files", "--files", receipt]) else { continue }
            let root = parseInstallRoot(info)
            for line in files.split(separator: "\n") {
                if let entry = topLevelEntry(root.appendingPathComponent(String(line))) { paths.insert(entry) }
            }
        }
        guard paths.count <= maximumEntries else { return [] }

        let own = Set(receipts)
        var related: [URL] = []
        for path in paths.sorted(by: { $0.path < $1.path }) where FileManager.default.fileExists(atPath: path.path) {
            if await owners(of: path).allSatisfy(own.contains) { related.append(path) }
        }
        return related
    }

    /// Righe da eseguire come amministratore per dimenticare le ricevute. Non tocca file.
    static func forgetCommands(_ receipts: [String]) -> [String] {
        receipts.map { "/usr/sbin/pkgutil --forget \(ElevatedShell.shellQuoted($0))" }
    }

    /// La voce da proporre per un file installato: "/Library/Application Support/Foo/a/b"
    /// diventa "/Library/Application Support/Foo". `nil` fuori dalle cartelle note.
    static func topLevelEntry(_ file: URL) -> URL? {
        let path = file.standardizedFileURL.path
        for folder in libraryFolders.map({ "/Library/" + $0 }) + [localBin] where path.hasPrefix(folder + "/") {
            guard let name = path.dropFirst(folder.count + 1).split(separator: "/").first.map(String.init),
                  LeftoverFinder.isSafeComponent(name),
                  !name.lowercased().hasPrefix("com.apple."), name != "Apple" else { return nil }
            return URL(fileURLWithPath: folder).appendingPathComponent(name)
        }
        return nil
    }

    static func parseOwners(_ output: String) -> [String] {
        values(of: "pkgid", in: output)
    }

    /// La cartella a cui sono relativi i percorsi di `pkgutil --files`.
    static func parseInstallRoot(_ output: String) -> URL {
        let volume = values(of: "volume", in: output).first ?? "/"
        let location = values(of: "location", in: output).first ?? ""
        return URL(fileURLWithPath: volume).appendingPathComponent(location).standardizedFileURL
    }

    private static func values(of key: String, in output: String) -> [String] {
        output.split(separator: "\n").compactMap { line in
            guard line.hasPrefix(key + ":") else { return nil }
            let value = line.dropFirst(key.count + 1).trimmingCharacters(in: .whitespaces)
            return value.isEmpty ? nil : value
        }
    }

    private static func pkgutil(_ arguments: [String]) async -> String? {
        await ProcessRunner.successfulOutput("/usr/sbin/pkgutil", arguments, timeout: 30)
    }
}
