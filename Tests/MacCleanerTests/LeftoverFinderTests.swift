import Foundation
import Testing
@testable import MacCleaner

struct LeftoverFinderTests {
    private let id = "com.example.foo"
    private let uuid = "0A1B2C3D-0000-1111-2222-333344445555"

    private func withFinder(_ body: (LeftoverFinder, URL) throws -> Void) throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let finder = LeftoverFinder(home: root.appendingPathComponent("home"), systemLibrary: root.appendingPathComponent("Library"))
        try body(finder, root)
    }

    private func job(_ label: String, program: String) throws -> Data {
        try PropertyListSerialization.data(fromPropertyList: ["Label": label, "ProgramArguments": [program, "-x"]], format: .xml, options: 0)
    }

    /// Residui trovati che esistono davvero, per nome.
    private func existing(_ finder: LeftoverFinder, _ identity: LeftoverFinder.Identity, others: Set<String> = []) -> [String: LeftoverConfidence] {
        let found = finder.candidates(for: identity, otherBundleIdentifiers: others)
            .filter { FileManager.default.fileExists(atPath: $0.path.path) }
        return Dictionary(found.map { ($0.path.lastPathComponent, $0.confidence) }, uniquingKeysWith: { first, _ in first })
    }

    private var identity: LeftoverFinder.Identity {
        .init(bundleIdentifier: id, appName: "Foo", bundleURL: URL(fileURLWithPath: "/Applications/Foo.app"))
    }

    @Test func onlyCertainUserLeftoversArePreselected() throws {
        try withFinder { finder, root in
            for path in [
                "home/Library/Caches/\(id)/a", "home/Library/Preferences/ByHost/\(id).\(uuid).plist",
                "home/Library/Preferences/ByHost/\(id).helper.\(uuid).plist",
                "home/Library/Group Containers/ABCDE12345.\(id)/a", "home/Library/Group Containers/ABCDE12345.suite/a",
                "home/Library/Group Containers/ABCDE12345.altro/a", "Library/Application Support/Foo/a"
            ] { try root.createFile(path) }
            var identity = identity
            identity.appGroups = ["ABCDE12345.suite"]

            #expect(existing(finder, identity) == [
                id: .exact,
                "\(id).\(uuid).plist": .exact,
                "ABCDE12345.\(id)": .shared,
                "ABCDE12345.suite": .shared,
                "Foo": .system
            ])
        }
    }

    @Test func attributesLaunchdJobsToTheRightApp() throws {
        try withFinder { finder, root in
            let helpers = root.appendingPathComponent("Library/PrivilegedHelperTools").path
            try root.createFile("home/Library/LaunchAgents/agent.plist", job("qualsiasi", program: "/Applications/Foo.app/Contents/MacOS/agent"))
            try root.createFile("home/Library/LaunchAgents/altra.plist", job("qualsiasi", program: "/Applications/Foo.app.old/agent"))
            try root.createFile("Library/LaunchDaemons/helper.plist", job("\(id).helper", program: "\(helpers)/\(id).helper"))
            try root.createFile("Library/PrivilegedHelperTools/\(id).helper")
            try root.createFile("Library/LaunchDaemons/updater.plist", job("\(id).updater", program: "/usr/local/x"))
            try root.createFile("Library/LaunchDaemons/beta.plist", job("\(id).beta.agent", program: "/usr/local/x"))
            var identity = identity
            identity.helperLabels = ["\(id).helper"]

            #expect(existing(finder, identity, others: ["\(id).beta"]) == [
                "agent.plist": .exact,
                "helper.plist": .system,
                "\(id).helper": .system,
                "updater.plist": .possible
            ])
        }
    }

    @Test func unsafeIdentifiersNeverPointAtWholeFolders() throws {
        try withFinder { finder, root in
            try root.createFile("home/Library/Caches/altra-app/a")
            for unsafe in ["", " ", ".", "..", "../Documents", "a/b"] {
                let identity = LeftoverFinder.Identity(bundleIdentifier: unsafe, appName: unsafe, bundleURL: URL(fileURLWithPath: "/Applications/X.app"), helperLabels: [unsafe])
                #expect(finder.candidates(for: identity, otherBundleIdentifiers: []).isEmpty, "\(unsafe)")
            }
        }
    }

    @Test func appleAppsNeverReachSharedOrSystemFiles() throws {
        try withFinder { finder, root in
            try root.createFile("home/Library/Group Containers/group.com.apple.notes/a")
            try root.createFile("Library/Application Support/Notes/a")
            let apple = LeftoverFinder.Identity(bundleIdentifier: "com.apple.notes", appName: "Notes", bundleURL: URL(fileURLWithPath: "/Applications/Notes.app"))
            #expect(existing(finder, apple).isEmpty)
        }
    }

    @Test func removableOnlyDirectlyInsideKnownFolders() {
        let finder = LeftoverFinder(home: URL(fileURLWithPath: "/Users/test"))
        for path in ["/Users/test/Library/Caches/\(id)", "/Library/LaunchDaemons/x.plist", "/usr/local/bin/foo", "/Users/test/Library/Preferences/ByHost/x.plist"] {
            #expect(finder.isRemovable(URL(fileURLWithPath: path)), "\(path)")
        }
        for path in [
            "/", "/Library", "/Library/LaunchDaemons", "/Users/test/Library/Caches", "/Users/test/Library/Preferences/ByHost",
            "/Users/test/Documents/x", "/Users/test/Library/Caches/a/b", "/Users/test/Library/Caches/../../Documents", "/usr/bin/x", "/System/Library/x"
        ] {
            #expect(!finder.isRemovable(URL(fileURLWithPath: path)), "\(path)")
        }
    }

    @Test func everyCandidateIsRemovable() {
        let finder = LeftoverFinder(home: URL(fileURLWithPath: "/Users/test"))
        for candidate in finder.candidates(for: identity, otherBundleIdentifiers: []) {
            #expect(finder.isRemovable(candidate.path), "\(candidate.path.path)")
        }
    }

    @Test func nothingIsPreselectedWithASecondCopy() {
        let app = AppBundleInfo(bundleURL: URL(fileURLWithPath: "/Applications/Foo.app"), bundleIdentifier: id, version: nil, architectures: [], sizeBytes: 0)
        let leftovers = [LeftoverFile(path: URL(fileURLWithPath: "/a"), sizeBytes: 1), LeftoverFile(path: URL(fileURLWithPath: "/b"), sizeBytes: 1, confidence: .shared)]
        #expect(UninstallCandidate(app: app, leftovers: leftovers).preselectedLeftovers == [URL(fileURLWithPath: "/a")])
        #expect(UninstallCandidate(app: app, leftovers: leftovers, hasOtherCopy: true).preselectedLeftovers.isEmpty)
    }

    @Test func parsesAppGroupsFromEntitlements() throws {
        let data = try PropertyListSerialization.data(fromPropertyList: ["com.apple.security.application-groups": ["group.foo"]], format: .xml, options: 0)
        #expect(UninstallerService.parseAppGroups(String(decoding: data, as: UTF8.self) + "\0") == ["group.foo"])
        #expect(UninstallerService.parseAppGroups("").isEmpty)
    }

    @Test func parsesPkgutilOutput() {
        let fileInfo = "volume: /\npath: /Applications/Foo.app\n\npkgid: com.example.pkg\npkg-version: 1.0\n\npkgid: com.example.altro\n"
        #expect(PackageReceipts.parseOwners(fileInfo) == ["com.example.pkg", "com.example.altro"])
        #expect(PackageReceipts.parseInstallRoot("package-id: x\nvolume: /\nlocation: Applications\n").path == "/Applications")
        #expect(PackageReceipts.parseInstallRoot("package-id: x\nvolume: /\nlocation: \n").path == "/")
    }

    @Test func collapsesReceiptFilesToKnownFolders() {
        func entry(_ path: String) -> String? { PackageReceipts.topLevelEntry(URL(fileURLWithPath: path))?.path }
        #expect(entry("/Library/Application Support/Foo/a/b.txt") == "/Library/Application Support/Foo")
        #expect(entry("/usr/local/bin/foo") == "/usr/local/bin/foo")
        #expect(entry("/Library/LaunchDaemons/com.apple.x.plist") == nil)
        #expect(entry("/Applications/Foo.app/Contents/Info.plist") == nil)
        #expect(entry("/usr/bin/foo") == nil)
        #expect(entry("/Library/Application Support/../../etc/x") == nil)
    }
}
