import Foundation

/// Esegue uno script shell con privilegi di amministratore tramite un'unica richiesta
/// di password/Touch ID di sistema (AppleScript `do shell script ... with administrator
/// privileges`). Usato per le poche operazioni che richiedono root: disattivare
/// LaunchAgents di sistema, svuotare la cache DNS.
///
/// Nota: `UniversalAppThinner` prepara da sé il proprio script (più lungo, con gestione
/// d'errore specifica per il gate TCC "Gestione app") e riusa solo `runAppleScript`.
enum ElevatedShell {
    struct Result {
        let success: Bool
        let errorMessage: String?
        var cancelled = false
    }

    /// Perché serve la password: compare nella finestra di macOS, che altrimenti nomina
    /// solo "osascript".
    enum Reason: String, CaseIterable {
        case flushDNS, purgeMemory, rebuildSpotlight, uninstall, forgetReceipts, disableLoginItem, restore, thinApp

        func prompt(_ language: AppLanguage) -> String {
            Localization.string("elevation.\(rawValue)", language: language)
        }
    }

    static func run(_ scriptLines: [String], reason: Reason) async -> Result {
        let (exitCode, stderr) = await runRaw(scriptLines, reason: reason)
        if exitCode == 0 { return Result(success: true, errorMessage: nil) }
        if stderr.contains("User canceled") || stderr.contains("-128") {
            return Result(success: false, errorMessage: Localization.string("svc.elevation_cancelled", language: AppLanguage.current), cancelled: true)
        }
        return Result(success: false, errorMessage: Localization.string("svc.elevation_failed", language: AppLanguage.current))
    }

    static func runRaw(_ scriptLines: [String], reason: Reason) async -> (exitCode: Int32, stderr: String) {
        let scriptFile = FileManager.default.temporaryDirectory.appendingPathComponent("diskwand_elevated_\(UUID().uuidString).sh")
        do {
            try (["set -e"] + scriptLines).joined(separator: "\n").write(to: scriptFile, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: scriptFile.path)
        } catch {
            return (-1, error.localizedDescription)
        }
        defer { try? FileManager.default.removeItem(at: scriptFile) }

        let shellCommand = "/bin/bash " + shellQuoted(scriptFile.path)
        return await runAppleScript(appleScript(for: shellCommand, reason: reason))
    }

    static func appleScript(for shellCommand: String, reason: Reason, language: AppLanguage = .current) -> String {
        "do shell script \(appleScriptQuoted(shellCommand))"
            + " with prompt \(appleScriptQuoted(reason.prompt(language))) with administrator privileges"
    }

    /// Vero se l'utente può già spostare `url` secondo i permessi del file. Se lo spostamento
    /// fallisce lo stesso, il blocco è di macOS (es. "Gestione app") e vale anche per root:
    /// chiedere la password sarebbe inutile.
    static func isMovableWithoutPassword(_ url: URL) -> Bool {
        let fm = FileManager.default
        return fm.isWritableFile(atPath: url.path)
            && fm.isWritableFile(atPath: url.deletingLastPathComponent().path)
    }

    /// Senza timeout, perché la richiesta di password può restare aperta a lungo, e non
    /// annullabile, perché lo script potrebbe essere già a metà delle sue modifiche.
    static func runAppleScript(_ source: String) async -> (exitCode: Int32, stderr: String) {
        do {
            let output = try await ProcessRunner.run("/usr/bin/osascript", ["-e", source], timeout: nil, cancellable: false)
            return (output.exitCode, output.stderr)
        } catch {
            return (-1, error.localizedDescription)
        }
    }

    static func shellQuoted(_ path: String) -> String {
        "'" + path.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    static func appleScriptQuoted(_ s: String) -> String {
        "\"" + s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }
}
