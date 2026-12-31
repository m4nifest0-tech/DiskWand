import Foundation

/// Trova l'app a cui appartiene una cache, un log o un'altra cartella di `~/Library`.
///
/// Risponde solo se l'app è installata e il nome della cartella la indica senza ambiguità:
/// un'icona generica è meglio di quella dell'app sbagliata.
struct AppOwner {
    /// Posizione dell'app con questo bundle identifier, `nil` se non è installata.
    let locate: (String) -> URL?
    /// App installate, per nome in minuscolo e senza ".app".
    let appsByName: [String: URL]
    var contents: (URL) -> [String] = { (try? FileManager.default.contentsOfDirectory(atPath: $0.path)) ?? [] }

    func app(for path: URL) -> URL? {
        let components = path.pathComponents
        if let bundle = components.firstIndex(where: { $0.hasSuffix(".app") }) {
            return URL(fileURLWithPath: NSString.path(withComponents: Array(components[...bundle])))
        }
        guard let library = components.firstIndex(of: "Library"), components.count > library + 1 else { return nil }
        let inside = Array(components[(library + 1)...])

        if let identifier = Self.knownFolders.first(where: { inside.starts(with: $0.folder) })?.identifier {
            return locate(identifier)
        }
        guard inside.count > 1, Self.perAppFolders.contains(inside[0]) else { return nil }
        // Google tiene qui le cache di più app: vale Chrome solo se c'è solo lui.
        if inside.count == 2, inside[1] == "Google" {
            return contents(path).filter { !$0.hasPrefix(".") } == ["Chrome"] ? locate("com.google.Chrome") : nil
        }
        return app(named: inside[1])
    }

    private func app(named folder: String) -> URL? {
        var name = folder
        for suffix in [".savedState", ".binarycookies", ".plist", ".log"] where name.hasSuffix(suffix) {
            name.removeLast(suffix.count)
        }
        if let app = appsByName[name.lowercased()] { return app }

        // I contenitori di gruppo hanno davanti "group." o il codice dello sviluppatore.
        var parts = name.split(separator: ".").map(String.init)
        if let first = parts.first, first == "group" || first.range(of: "^[A-Z0-9]{10}$", options: .regularExpression) != nil {
            parts.removeFirst()
        }
        guard parts.count >= 2 else { return nil }
        // "com.microsoft.VSCode.ShipIt" è di "com.microsoft.VSCode". Sotto le tre parti resta
        // solo lo sviluppatore, che può avere molte app.
        while true {
            if let app = locate(parts.joined(separator: ".")) { return app }
            guard parts.count > 3 else { return nil }
            parts.removeLast()
        }
    }

    /// Cartelle con una voce per ogni app.
    private static let perAppFolders: Set<String> = [
        "Caches", "Logs", "Containers", "Group Containers", "Application Support",
        "Saved Application State", "HTTPStorages", "WebKit", "Preferences", "Cookies"
    ]

    /// Cartelle il cui nome non basta a riconoscere l'app.
    private static let knownFolders: [(folder: [String], identifier: String)] = [
        (["Caches", "Google", "Chrome"], "com.google.Chrome"),
        (["Application Support", "Google", "Chrome"], "com.google.Chrome"),
        (["Caches", "BraveSoftware"], "com.brave.Browser"),
        (["Application Support", "BraveSoftware"], "com.brave.Browser"),
        (["Caches", "Firefox"], "org.mozilla.firefox"),
        (["Application Support", "Firefox"], "org.mozilla.firefox"),
        (["Caches", "Microsoft Edge"], "com.microsoft.edgemac"),
        (["Application Support", "Microsoft Edge"], "com.microsoft.edgemac"),
        (["Group Containers", "HUAQ24HBR6.dev.orbstack"], "dev.kdrag0n.MacVirt"),
        (["Developer", "Xcode"], "com.apple.dt.Xcode"),
        (["Developer", "CoreSimulator"], "com.apple.dt.Xcode"),
        (["Mail"], "com.apple.mail"),
        (["Messages"], "com.apple.MobileSMS"),
        (["Safari"], "com.apple.Safari")
    ]
}
