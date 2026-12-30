import Foundation
import Testing
@testable import PuliziaMac

struct DuplicateSelectionTests {
    private func file(
        _ path: String,
        _ storage: StorageID,
        day: Int? = nil,
        hasOtherHardlinks: Bool = false
    ) -> DuplicateFile {
        DuplicateFile(
            path: URL(fileURLWithPath: path),
            sizeBytes: 100,
            storage: storage,
            hasOtherHardlinks: hasOtherHardlinks,
            modificationDate: day.map { Date(timeIntervalSince1970: Double($0) * 86_400) }
        )
    }

    private func names(_ files: [DuplicateFile], _ strategy: DuplicateSelection.Strategy) -> Set<String> {
        let group = DuplicateGroup(id: "x", sizeBytes: 100, files: files)
        return Set(DuplicateSelection.proposal(for: [group], strategy: strategy).map(\.lastPathComponent))
    }

    @Test func keepsTheOldestOrTheNewestCopy() {
        let files = [
            file("/t/mid", .file(device: 1, inode: 1), day: 2),
            file("/t/old", .file(device: 1, inode: 2), day: 1),
            file("/t/new", .file(device: 1, inode: 3), day: 3)
        ]
        #expect(names(files, .keepOldest) == ["mid", "new"])
        #expect(names(files, .keepNewest) == ["mid", "old"])
    }

    @Test func prefersTheOriginalNameWhenDatesMatchAndNeverKeepsAnUndatedCopy() {
        let files = [
            file("/t/a copia.pdf", .file(device: 1, inode: 1), day: 1),
            file("/t/sub/a.pdf", .file(device: 1, inode: 2), day: 1),
            file("/t/a.pdf", .file(device: 1, inode: 3), day: 1),
            file("/b", .file(device: 1, inode: 4))
        ]
        for strategy in DuplicateSelection.Strategy.allCases {
            let kept = DuplicateSelection.fileToKeep(in: DuplicateGroup(id: "x", sizeBytes: 100, files: files), strategy: strategy)
            #expect(kept?.path.path == "/t/a.pdf")
        }
    }

    @Test func skipsCopiesThatWouldFreeNoSpace() {
        let files = [
            file("/t/kept", .clone(device: 1, id: 7), day: 1),
            file("/t/clone-of-kept", .clone(device: 1, id: 7), day: 2),
            file("/t/other", .clone(device: 1, id: 8), day: 3),
            file("/t/clone-of-other", .clone(device: 1, id: 8), day: 4),
            file("/t/linked", .file(device: 1, inode: 9), day: 5, hasOtherHardlinks: true)
        ]
        #expect(names(files, .keepOldest) == ["other", "clone-of-other"])
    }

    /// Ogni combinazione di quattro copie: due archivi condivisi possibili, date presenti o
    /// no, hardlink o no.
    @Test func alwaysLeavesACopyAndSelectsOnlyWhatFreesSpace() {
        for bits in 0..<(1 << 12) {
            let files = (0..<4).map { index -> DuplicateFile in
                let options = bits >> (index * 3)
                let isClone = options & 1 != 0
                return file(
                    "/t/\(index)",
                    isClone ? .clone(device: 1, id: 1) : .file(device: 1, inode: UInt64(index + 10)),
                    day: options & 2 != 0 ? index : nil,
                    hasOtherHardlinks: !isClone && options & 4 != 0
                )
            }
            let group = DuplicateGroup(id: "x", sizeBytes: 100, files: files)
            for strategy in DuplicateSelection.Strategy.allCases {
                let selection = DuplicateSelection.proposal(for: [group], strategy: strategy)
                let selectedStorages = Set(files.filter { selection.contains($0.path) }.map(\.storage))
                #expect(selection.count < files.count)
                #expect(DuplicateSelection.groupsLosingEveryCopy([group], selection: selection) == 0)
                #expect(group.freedBytes(removing: selection) == Int64(selectedStorages.count) * 100)
            }
        }
    }

    @Test func countsGroupsWithEveryCopySelected() {
        let first = DuplicateGroup(id: "1", sizeBytes: 100, files: [
            file("/t/a", .file(device: 1, inode: 1)), file("/t/b", .file(device: 1, inode: 2))
        ])
        let second = DuplicateGroup(id: "2", sizeBytes: 100, files: [
            file("/t/c", .file(device: 1, inode: 3)), file("/t/d", .file(device: 1, inode: 4))
        ])
        let selection = Set([first.files[0], first.files[1], second.files[0]].map(\.path))
        #expect(DuplicateSelection.groupsLosingEveryCopy([first, second], selection: selection) == 1)
    }
}
