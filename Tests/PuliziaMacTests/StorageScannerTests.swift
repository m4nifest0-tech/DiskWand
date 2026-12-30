import Foundation
import Testing
@testable import PuliziaMac

struct StorageScannerTests {
    private static let udid = "B1CD8B99-16E1-4841-BA5F-7C38776E41F6"
    private static let bootedUDID = "9F868F6D-5AD8-4400-A564-C85CAB6C18AD"

    private static let simulators = [
        SimulatorDevice(udid: udid, name: "iPhone 13", runtime: "iOS 16.0", isShutdown: true, isAvailable: false),
        SimulatorDevice(udid: bootedUDID, name: "iPhone 14", runtime: "iOS 16.0", isShutdown: false, isAvailable: true)
    ]

    private func makeHome() throws -> URL {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        for path in [
            "Library/Application Support/MobileSync/Backup/00008030-ABC/Manifest.db",
            "Library/Messages/Attachments/foto.heic",
            "Library/Developer/Xcode/iOS DeviceSupport/18.2 (22C152)/Symbols/a",
            "Library/Developer/Xcode/DerivedData/x",
            "Library/Developer/CoreSimulator/Devices/\(Self.udid)/data/a",
            "Library/Developer/CoreSimulator/Devices/\(Self.bootedUDID)/data/a",
            "Library/Containers/com.docker.docker/Data/vms/0/Docker.raw",
            ".gradle/caches/a",
            ".gradle/gradle.properties"
        ] { try home.createFile(path) }
        return home
    }

    @Test func skipsPersonalDataUnlessEnabled() async throws {
        let home = try makeHome()
        defer { try? FileManager.default.removeItem(at: home) }

        let off = await StorageScanner.scan(includePersonal: false, home: home, listSimulators: { nil })
        #expect(!off.items.contains { $0.group.isPersonal })
        #expect(!off.items.isEmpty)

        let on = await StorageScanner.scan(includePersonal: true, home: home, listSimulators: { nil })
        #expect(Set(on.items.map(\.group)).isSuperset(of: [.iosBackups, .messaging]))
    }

    @Test func assignsTheSafeActionToEachGroup() async throws {
        let home = try makeHome()
        defer { try? FileManager.default.removeItem(at: home) }
        let items = await StorageScanner.scan(includePersonal: true, home: home, listSimulators: { Self.simulators }).items
        func actions(_ group: StorageGroup) -> [StorageItem.Action] { items.filter { $0.group == group }.map(\.action) }

        #expect(actions(.containers) == [.reportOnly])
        #expect(actions(.messaging) == [.reportOnly])
        #expect(actions(.iosBackups) == [.moveToTrash])
        #expect(actions(.deviceSupport) == [.moveToTrash])
        #expect(items.first { $0.group == .developerCaches }?.path.lastPathComponent == "caches")
        // Quello avviato non si può eliminare.
        #expect(Set(actions(.simulators)) == [.deleteSimulator(udid: Self.udid), .reportOnly])
    }

    @Test func simulatorsAreReportOnlyWithoutSimctl() async throws {
        let home = try makeHome()
        defer { try? FileManager.default.removeItem(at: home) }
        let items = await StorageScanner.scan(includePersonal: false, home: home, listSimulators: { nil }).items
        #expect(items.filter { $0.group == .simulators }.map(\.action) == [.reportOnly])
    }

    @Test func respectsExcludedFolders() async throws {
        let home = try makeHome()
        defer { try? FileManager.default.removeItem(at: home) }
        let excluded = [home.appendingPathComponent(".gradle"), home.appendingPathComponent("Library")]
        let items = await StorageScanner.scan(includePersonal: true, excludedFolders: excluded, home: home, listSimulators: { Self.simulators }).items
        #expect(items.isEmpty)
    }

    @Test func cleaningNeverTouchesReportOnlyItems() async {
        func item(_ name: String, _ action: StorageItem.Action) -> StorageItem {
            StorageItem(title: name, detail: nil, path: URL(fileURLWithPath: "/x/\(name)"), group: .containers, sizeBytes: 10, action: action)
        }
        var moved: [String] = []
        var deleted: [String] = []
        let result = await StorageCleaner.clean(
            [item("docker", .reportOnly), item("cache", .moveToTrash), item("ok", .deleteSimulator(udid: "ok")), item("ko", .deleteSimulator(udid: "ko"))],
            move: { moved += $0.map(\.lastPathComponent); return [] },
            deleteSimulator: { deleted.append($0); return $0 == "ok" }
        )
        #expect(moved == ["cache"])
        #expect(deleted == ["ok", "ko"])
        #expect(result.freedBytes == 20)
        #expect(result.failures.map(\.path.lastPathComponent) == ["ko"])
    }

    @Test func parsesSimctlOutput() throws {
        let json = """
        {"devices": {
          "com.apple.CoreSimulator.SimRuntime.iOS-16-0": [
            {"udid": "\(Self.udid)", "name": "iPhone 13", "state": "Shutdown", "isAvailable": false, "dataPathSize": 1}
          ],
          "com.apple.CoreSimulator.SimRuntime.watchOS-9-0": [
            {"udid": "all", "name": "Non valido", "state": "Shutdown", "isAvailable": true}
          ]
        }}
        """
        #expect(SimulatorService.parse(Data(json.utf8)) == [Self.simulators[0]])
        #expect(SimulatorService.parse(Data("errore".utf8)) == nil)
    }

    @Test func refusesToDeleteAnythingButAUDID() async {
        #expect(await SimulatorService.delete(udid: "all") == false)
        #expect(await SimulatorService.delete(udid: "unavailable") == false)
    }

    @Test func parsesBackupInfo() throws {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let plist: [String: Any] = ["Device Name": "iPhone di prova", "Product Version": "18.2", "Last Backup Date": date]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        #expect(StorageScanner.parseBackupInfo(data) == .init(deviceName: "iPhone di prova", osVersion: "18.2", date: date))
    }

    @Test func allGroupsAreLocalized() {
        for key in StorageGroup.allCases.flatMap({ [$0.titleKey, $0.noteKey] }) + LeftoverConfidence.allCases.compactMap(\.labelKey)
            + BrowserPrivacyItem.Kind.allCases.map(\.titleKey) {
            #expect(Localization.string(key, language: .italian) != key)
        }
    }
}

extension URL {
    /// Crea un file non vuoto, e le sue cartelle, sotto questa cartella di prova.
    func createFile(_ relativePath: String, _ data: Data = Data("contenuto".utf8)) throws {
        let file = appendingPathComponent(relativePath)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: file)
    }
}
