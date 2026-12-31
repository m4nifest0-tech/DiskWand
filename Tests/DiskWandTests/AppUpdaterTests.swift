import Foundation
import Sparkle
import Testing
@testable import DiskWand

/// Download, firma e sostituzione dell'app si provano in CI con Scripts/check_app_update.sh.
@MainActor
struct AppUpdaterTests {
    private func error(_ code: SUError) -> NSError {
        NSError(domain: SUSparkleErrorDomain, code: Int(code.rawValue))
    }

    @Test func reportsWhyAnUpdateFailed() {
        func failure(_ code: SUError, installing: Bool = true) -> AppUpdateFailure {
            AppUpdater.failure(code: Int(code.rawValue), whileInstalling: installing)
        }
        #expect(failure(.installationWriteNoPermissionError) == .permission)
        #expect(failure(.runningTranslocated, installing: false) == .location)
        #expect(failure(.installationCanceledError) == .cancelled)
        #expect(failure(.signatureError) == .install)
        #expect(failure(.appcastError, installing: false) == .check)
    }

    @Test func downloadProgressNeedsAKnownSize() {
        #expect(AppUpdater.fraction(received: 10, expected: 0) == nil)
        #expect(AppUpdater.fraction(received: 25, expected: 100) == 0.25)
        #expect(AppUpdater.fraction(received: 120, expected: 100) == 1)
    }

    @Test func errorsStayVisibleAfterTheSessionEnds() {
        let updater = AppUpdater()
        updater.showDownloadInitiated {}
        #expect(updater.state == .downloading(nil))
        updater.showUpdaterError(error(.signatureError)) {}
        updater.dismissUpdateInstallation()
        updater.fail(error(.signatureError))
        #expect(updater.state == .failed(.install))
    }

    @Test func dismissingHalfwayMeansCancelled() {
        let updater = AppUpdater()
        updater.showDownloadDidStartExtractingUpdate()
        updater.dismissUpdateInstallation()
        #expect(updater.state == .failed(.cancelled))
    }

    @Test func missingUpdateIsNotAnError() {
        let updater = AppUpdater()
        updater.showUpdateNotFoundWithError(error(.noUpdateError)) {}
        updater.fail(error(.noUpdateError))
        #expect(updater.state == .upToDate)
    }
}
