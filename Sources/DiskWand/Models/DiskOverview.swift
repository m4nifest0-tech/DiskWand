import Foundation

struct DiskOverview {
    let totalBytes: Int64
    let freeBytes: Int64

    var usedBytes: Int64 { max(totalBytes - freeBytes, 0) }
    var usedFraction: Double {
        guard totalBytes > 0 else { return 0 }
        return Double(usedBytes) / Double(totalBytes)
    }

    static func current() -> DiskOverview? {
        let root = URL(fileURLWithPath: "/")
        guard let values = try? root.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityKey, .volumeAvailableCapacityForImportantUsageKey]),
              let total = values.volumeTotalCapacity else { return nil }
        // Il valore "per uso importante" include lo spazio che macOS può liberare da solo, ma
        // può mancare o valere 0: senza ripiego il disco risulterebbe pieno.
        let important = values.volumeAvailableCapacityForImportantUsage ?? 0
        let free = important > 0 ? important : Int64(values.volumeAvailableCapacity ?? 0)
        return DiskOverview(totalBytes: Int64(total), freeBytes: free)
    }
}
