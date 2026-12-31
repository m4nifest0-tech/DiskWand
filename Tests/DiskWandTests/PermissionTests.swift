import Foundation
import Testing
@testable import DiskWand

struct PermissionTests {
    @Test func oneDeniedFolderMeansAccessIsMissing() {
        #expect(FullDiskAccess.status(ofProbes: [true, true]) == .granted)
        #expect(FullDiskAccess.status(ofProbes: [true, false]) == .missing)
        #expect(FullDiskAccess.status(ofProbes: [nil, true]) == .granted)
        #expect(FullDiskAccess.status(ofProbes: [nil, nil]) == .unknown)
    }

    @Test func probeTellsReadableDeniedAndAbsentFoldersApart() throws {
        let fm = FileManager.default
        let home = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: home) }
        #expect(FullDiskAccess.status(home: home) == .unknown)

        let trash = home.appendingPathComponent(".Trash")
        try fm.createDirectory(at: trash, withIntermediateDirectories: true)
        #expect(FullDiskAccess.status(home: home) == .granted)

        try fm.setAttributes([.posixPermissions: 0], ofItemAtPath: trash.path)
        defer { try? fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: trash.path) }
        #expect(FullDiskAccess.status(home: home) == .missing)
    }

    @Test func manualAddStartsWithMacOS27_3() {
        func requires(_ major: Int, _ minor: Int) -> Bool {
            FullDiskAccess.requiresManualAdd(.init(majorVersion: major, minorVersion: minor, patchVersion: 1))
        }
        #expect(!requires(26, 6))
        #expect(!requires(27, 2))
        #expect(requires(27, 3))
        #expect(requires(28, 0))
    }

    @MainActor
    @Test func reminderCanBeDismissedAndReturnsWhenAccessIsLost() throws {
        let suite = "PermissionTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var status = FullDiskAccess.Status.missing

        let center = PermissionCenter(defaults: defaults, probe: { status })
        #expect(center.showsReminder)
        #expect(!center.wasLost)
        center.dismissReminder()
        #expect(!center.showsReminder)
        #expect(!PermissionCenter(defaults: defaults, probe: { status }).showsReminder)

        status = .granted
        center.refresh()
        #expect(!center.showsReminder)

        // Come dopo un aggiornamento che macOS non riconosce: nuova istanza, permesso assente.
        status = .missing
        let updated = PermissionCenter(defaults: defaults, probe: { status })
        #expect(updated.showsReminder)
        #expect(updated.wasLost)
    }

    @MainActor
    @Test func everyPasswordRequestStatesItsReasonInValidAppleScript() throws {
        for reason in ElevatedShell.Reason.allCases {
            for language in AppLanguage.allCases {
                let prompt = reason.prompt(language)
                #expect(prompt.hasPrefix("DiskWand "), "Manca il motivo per \(reason)")
                let source = ElevatedShell.appleScript(for: "/bin/bash '/tmp/a \"b\".sh'", reason: reason, language: language)
                #expect(source.contains(prompt))
                // Compila soltanto: non esegue nulla e non chiede password.
                var error: NSDictionary?
                let script = try #require(NSAppleScript(source: source))
                let compiled = script.compileAndReturnError(&error)
                #expect(compiled, "\(String(describing: error))")
            }
        }
    }

    @Test func passwordIsPointlessForFilesTheUserCanAlreadyMove() throws {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }
        #expect(ElevatedShell.isMovableWithoutPassword(folder))
        #expect(!ElevatedShell.isMovableWithoutPassword(URL(fileURLWithPath: "/usr/bin")))
    }

    /// Le ricevute non sono recuperabili: non vanno eliminate se resta qualcosa sul disco.
    @Test func receiptsAreForgottenOnlyAfterEverythingIsGone() async throws {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }
        let leftover = folder.appendingPathComponent("L'app.app")

        let lines = UninstallerService.forgetReceiptsLines(["com.example.pkg"], afterRemoving: [leftover])
        #expect(lines.last == "/usr/sbin/pkgutil --forget 'com.example.pkg'")
        let script = (["set -e"] + lines.dropLast() + ["echo eliminata"]).joined(separator: "\n")

        #expect(await ProcessRunner.successfulOutput("/bin/bash", ["-c", script], timeout: 10) == "eliminata\n")
        try Data().write(to: leftover)
        #expect(await ProcessRunner.successfulOutput("/bin/bash", ["-c", script], timeout: 10) == nil)
    }
}
