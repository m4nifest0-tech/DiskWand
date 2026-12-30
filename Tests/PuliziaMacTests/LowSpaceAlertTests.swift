import Testing
@testable import PuliziaMac

struct LowSpaceAlertTests {
    /// Esito di una serie di controlli consecutivi, dati i GB liberi a ognuno.
    private func alerts(freeGB: [Int64], thresholdGB: Int, alreadyAlerted: Int? = nil) -> [Bool] {
        var alert = LowSpaceAlert(alertedThresholdGB: alreadyAlerted)
        return freeGB.map { alert.shouldAlert(freeBytes: $0 * 1_000_000_000, thresholdGB: thresholdGB) }
    }

    @Test func alertsOncePerDrop() {
        #expect(alerts(freeGB: [20, 19, 10], thresholdGB: 20) == [false, true, false])
    }

    @Test func rearmsOnlyWellAboveTheThreshold() {
        #expect(alerts(freeGB: [19, 21, 19], thresholdGB: 20) == [true, false, false])
        #expect(alerts(freeGB: [19, 22, 19], thresholdGB: 20) == [true, false, true])
    }

    @Test func remembersTheAlertAcrossLaunchesButNotForAnotherThreshold() {
        #expect(alerts(freeGB: [15], thresholdGB: 20, alreadyAlerted: 20) == [false])
        #expect(alerts(freeGB: [15], thresholdGB: 50, alreadyAlerted: 20) == [true])
    }
}
