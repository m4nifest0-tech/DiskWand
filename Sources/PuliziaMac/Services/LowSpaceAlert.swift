import Foundation

/// Decide quando avvisare che lo spazio libero è sotto la soglia: una volta sola per ogni
/// discesa, non a ogni controllo.
struct LowSpaceAlert {
    /// Soglie selezionabili, in GB decimali come quelli mostrati dal Finder.
    static let thresholdChoicesGB = [5, 10, 20, 50, 100]
    static let defaultThresholdGB = 20

    /// L'avviso si riarma solo quando lo spazio risale oltre la soglia di questo margine:
    /// oscillando attorno alla soglia si ripeterebbe di continuo.
    private static let rearmMargin = 1.1

    /// Soglia per cui l'avviso è già stato mostrato; `nil` se è pronto a scattare.
    private(set) var alertedThresholdGB: Int?

    init(alertedThresholdGB: Int? = nil) {
        self.alertedThresholdGB = alertedThresholdGB
    }

    static func isLow(freeBytes: Int64, thresholdGB: Int) -> Bool {
        freeBytes < bytes(thresholdGB)
    }

    /// Restituisce vero se va mostrato un nuovo avviso.
    mutating func shouldAlert(freeBytes: Int64, thresholdGB: Int) -> Bool {
        guard Self.isLow(freeBytes: freeBytes, thresholdGB: thresholdGB) else {
            if Double(freeBytes) >= Double(Self.bytes(thresholdGB)) * Self.rearmMargin {
                alertedThresholdGB = nil
            }
            return false
        }
        guard alertedThresholdGB != thresholdGB else { return false }
        alertedThresholdGB = thresholdGB
        return true
    }

    private static func bytes(_ gigabytes: Int) -> Int64 {
        Int64(gigabytes) * 1_000_000_000
    }
}
