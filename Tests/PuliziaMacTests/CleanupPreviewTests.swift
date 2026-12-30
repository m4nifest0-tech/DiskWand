import Foundation
import Testing
@testable import PuliziaMac

struct CleanupPreviewTests {
    @Test func expandsTrashContentsWithoutTouchingThem() async throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: root) }
        let trash = root.appendingPathComponent(".Trash")
        try fm.createDirectory(at: trash.appendingPathComponent("cartella"), withIntermediateDirectories: true)
        try Data(repeating: 1, count: 50_000).write(to: trash.appendingPathComponent("cartella/a.bin"))
        try Data(repeating: 1, count: 10_000).write(to: trash.appendingPathComponent("b.bin"))
        let cache = root.appendingPathComponent("cache")
        try Data(repeating: 1, count: 5_000).write(to: cache)
        let before = try fm.subpathsOfDirectory(atPath: root.path).sorted()

        let preview = await CleanupPreview.make(for: [
            CleanableItem(path: cache, category: .appCaches, sizeBytes: 5_000, isDirectory: false),
            CleanableItem(path: trash, category: .trash, sizeBytes: 60_000, isDirectory: true)
        ])

        #expect(preview.entries(for: .moveToTrash).map(\.path) == [cache])
        #expect(preview.entries(for: .deletePermanently).map(\.path.lastPathComponent) == ["cartella", "b.bin"])
        #expect(preview.reclaimableBytes >= 65_000)
        #expect(try fm.subpathsOfDirectory(atPath: root.path).sorted() == before)
    }

    private let sample = CleanupPreview(
        entries: [
            .init(path: URL(fileURLWithPath: "/Users/a/Perché, \"no\".dmg"), sizeBytes: 12, action: .moveToTrash, category: "downloadsInstallers"),
            .init(path: URL(fileURLWithPath: "/Users/a/.Trash/x"), sizeBytes: 3, action: .deletePermanently, category: "trash")
        ],
        flushesDNS: true,
        generatedAt: Date(timeIntervalSince1970: 0)
    )

    @Test func csvEscapesPaths() throws {
        let text = String(decoding: try sample.exported(as: .csv), as: UTF8.self)
        let lines = text.replacingOccurrences(of: "\u{FEFF}", with: "").components(separatedBy: "\r\n")
        #expect(lines == [
            "action,category,bytes,path",
            "move_to_trash,downloadsInstallers,12,\"/Users/a/Perché, \"\"no\"\".dmg\"",
            "delete_permanently,trash,3,\"/Users/a/.Trash/x\"",
            "flush_dns_cache,,,",
            ""
        ])
    }

    @Test func jsonContainsEveryItem() throws {
        let object = try JSONSerialization.jsonObject(with: sample.exported(as: .json))
        let json = try #require(object as? [String: Any])
        let items = try #require(json["items"] as? [[String: Any]])
        #expect(json["dryRun"] as? Bool == true)
        #expect(json["flushesDNSCache"] as? Bool == true)
        #expect(json["reclaimableBytes"] as? Int == 15)
        #expect(json["generatedAt"] as? String == "1970-01-01T00:00:00Z")
        #expect(items.map { $0["action"] as? String } == ["move_to_trash", "delete_permanently"])
        #expect(items.first?["path"] as? String == "/Users/a/Perché, \"no\".dmg")
    }

    @Test func reclaimableSpaceCanBeLowerThanTheSum() {
        let files = [(path: URL(fileURLWithPath: "/a"), sizeBytes: Int64(10)), (path: URL(fileURLWithPath: "/b"), sizeBytes: Int64(10))]
        #expect(CleanupPreview(moving: files, category: "duplicate").reclaimableBytes == 20)
        #expect(CleanupPreview(moving: files, category: "duplicate", reclaimableBytes: 10).reclaimableBytes == 10)
    }
}
