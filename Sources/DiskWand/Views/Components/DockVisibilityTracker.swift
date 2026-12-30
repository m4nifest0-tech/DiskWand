import SwiftUI
import AppKit

/// Nasconde l'icona dal Dock solo a finestra chiusa.
///
/// Per macOS l'icona nel Dock e la barra dei menù vanno insieme: con `.accessory`
/// l'app perde entrambe, e con la finestra in primo piano in alto resterebbero i menù
/// dell'app precedente (cliccandoli si torna a quell'app). Finché la finestra è aperta
/// serve quindi `.regular`.
struct DockVisibilityTracker: NSViewRepresentable {
    let hidesDockIcon: Bool

    func makeNSView(context: Context) -> TrackingView {
        let view = TrackingView()
        view.hidesDockIcon = hidesDockIcon
        return view
    }

    func updateNSView(_ view: TrackingView, context: Context) {
        view.hidesDockIcon = hidesDockIcon
    }

    final class TrackingView: NSView {
        var hidesDockIcon = false

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            let center = NotificationCenter.default
            center.removeObserver(self)
            guard let window else { return }
            center.addObserver(self, selector: #selector(showMenus), name: NSWindow.didBecomeKeyNotification, object: window)
            center.addObserver(self, selector: #selector(windowWillClose), name: NSWindow.willCloseNotification, object: window)
            showMenus()
        }

        @objc private func showMenus() {
            guard NSApp.activationPolicy() != .regular else { return }
            NSApp.setActivationPolicy(.regular)
            // La barra dei menù cambia solo con un'attivazione successiva al cambio di policy.
            DispatchQueue.main.async { NSApp.activate(ignoringOtherApps: true) }
        }

        @objc private func windowWillClose() {
            guard hidesDockIcon else { return }
            NSApp.setActivationPolicy(.accessory)
        }
    }
}
