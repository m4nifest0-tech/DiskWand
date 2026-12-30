import Foundation
import Testing
@testable import PuliziaMac

struct AppVersionTests {
    @Test func comparesNumericallyAndAcceptsReleaseTags() throws {
        let old = try #require(AppVersion("1.9.0"))
        let new = try #require(AppVersion("v1.10.0"))
        #expect(old < new)
        #expect(new.description == "1.10.0")
        #expect(AppVersion("v1.6.0") == AppVersion("1.6.0"))
    }

    /// "1.0" è la versione dichiarata da tutti i bundle fino alla 1.6.0.
    @Test(arguments: ["1.0", "", "v", "1.6", "1.6.0.1", "1.6.0-beta", "1..0", "1.+6.0", "a.b.c"])
    func rejectsAnythingElse(text: String) {
        #expect(AppVersion(text) == nil)
    }

    @Test func parsesTheLatestRelease() throws {
        let json = Data(#"{"tag_name":"v1.7.0","draft":false,"html_url":"https://example.com"}"#.utf8)
        #expect(try AppUpdateChecker.parseLatestVersion(json) == AppVersion("1.7.0"))
    }

    @Test(arguments: [#"{"tag_name":"nightly"}"#, #"{"message":"Not Found"}"#, "<html>"])
    func rejectsUnexpectedResponses(body: String) {
        #expect(throws: (any Error).self) { try AppUpdateChecker.parseLatestVersion(Data(body.utf8)) }
    }
}
