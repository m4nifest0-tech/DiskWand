// Controllo della CI: quando la finestra è aperta, la barra dei menù deve essere dell'app.
// Uso: check_menu_bar <bundle id> <open|closed>
import AppKit

let bundleID = CommandLine.arguments[1]
let expectsWindow = CommandLine.arguments[2] == "open"

guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first else {
    print("::error::\(bundleID) non è in esecuzione")
    exit(1)
}
let owner = NSWorkspace.shared.menuBarOwningApplication?.bundleIdentifier ?? "nessuna"
let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "nessuna"
let windows = (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? [])
    .filter { $0[kCGWindowOwnerPID as String] as? pid_t == app.processIdentifier && $0[kCGWindowLayer as String] as? Int == 0 }
    .count
let isRegular = app.activationPolicy == .regular
print("policy regular: \(isRegular), finestre: \(windows), barra dei menù: \(owner), in primo piano: \(front)")

let passed = expectsWindow
    ? isRegular && windows > 0 && owner == bundleID
    : !isRegular && windows == 0 && owner != bundleID
if !passed {
    print("::error::Stato inatteso con la finestra \(expectsWindow ? "aperta" : "chiusa")")
    exit(1)
}
