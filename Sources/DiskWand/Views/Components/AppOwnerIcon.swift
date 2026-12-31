import SwiftUI
import AppKit

/// Icona dell'app a cui appartiene un file o una cartella; se non si può stabilire con
/// certezza, quella che il Finder mostra per l'elemento stesso.
struct AppOwnerIcon: View {
    let path: URL
    /// Dove si trova ora l'elemento, se non è più in `path` (es. nel Cestino).
    var currentPath: URL?
    var size: CGFloat = 30

    /// Nome dell'app, più leggibile di "com.azienda.app"; `nil` se non si può stabilire.
    static func appName(for path: URL) -> String? {
        AppOwnerIcons.icon(for: path, currentPath: path).appName
    }

    var body: some View {
        let icon = AppOwnerIcons.icon(for: path, currentPath: currentPath ?? path)
        Image(nsImage: icon.image)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
            .help(icon.appName ?? "")
            .accessibilityHidden(true)
    }
}

/// Icone già cercate: le righe di un elenco vengono ridisegnate di continuo.
@MainActor
private enum AppOwnerIcons {
    struct Icon {
        let image: NSImage
        let appName: String?
    }

    private static var cache: [URL: Icon] = [:]

    private static let owner = AppOwner(
        locate: { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) },
        appsByName: installedAppsByName()
    )

    static func icon(for path: URL, currentPath: URL) -> Icon {
        if let cached = cache[currentPath] { return cached }
        let icon = makeIcon(for: path, currentPath: currentPath)
        cache[currentPath] = icon
        return icon
    }

    private static func makeIcon(for path: URL, currentPath: URL) -> Icon {
        if let app = owner.app(for: path), FileManager.default.fileExists(atPath: app.path) {
            return Icon(
                image: NSWorkspace.shared.icon(forFile: app.path),
                appName: app.deletingPathExtension().lastPathComponent
            )
        }
        if path.lastPathComponent == ".Trash", let trash = NSImage(named: NSImage.trashFullName) {
            return Icon(image: trash, appName: nil)
        }
        return Icon(image: NSWorkspace.shared.icon(forFile: currentPath.path), appName: nil)
    }

    private static func installedAppsByName() -> [String: URL] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let folders = [
            URL(fileURLWithPath: "/Applications"),
            URL(fileURLWithPath: "/Applications/Utilities"),
            URL(fileURLWithPath: "/System/Applications"),
            URL(fileURLWithPath: "/System/Applications/Utilities"),
            home.appendingPathComponent("Applications")
        ]
        let apps = folders.flatMap { FileSizeScanner.topLevelEntries(of: $0) }.filter { $0.pathExtension == "app" }
        return Dictionary(
            apps.map { ($0.deletingPathExtension().lastPathComponent.lowercased(), $0) },
            uniquingKeysWith: { first, _ in first }
        )
    }
}
