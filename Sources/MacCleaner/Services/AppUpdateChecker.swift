import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Legge da GitHub l'ultima Release pubblicata di MacCleaner. Non scarica né installa
/// nulla: l'app non è firmata con un account sviluppatore, quindi un aggiornamento
/// automatico non potrebbe verificare l'origine di ciò che installa.
enum AppUpdateChecker {
    /// Pagina da aprire nel browser. È fissa: nessun indirizzo viene preso dalla risposta.
    static let releasesPage = URL(string: "https://github.com/m4nifest0-tech/MacCleaner/releases/latest")!

    /// Esclude bozze e pre-release.
    private static let latestReleaseEndpoint = URL(string: "https://api.github.com/repos/m4nifest0-tech/MacCleaner/releases/latest")!

    enum Failure: Error {
        case unexpectedResponse
    }

    private struct Release: Decodable {
        let tag_name: String
    }

    static func latestVersion() async throws -> AppVersion {
        var request = URLRequest(url: latestReleaseEndpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }

        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw Failure.unexpectedResponse }
        return try parseLatestVersion(data)
    }

    static func parseLatestVersion(_ data: Data) throws -> AppVersion {
        guard let version = AppVersion(try JSONDecoder().decode(Release.self, from: data).tag_name) else {
            throw Failure.unexpectedResponse
        }
        return version
    }
}
