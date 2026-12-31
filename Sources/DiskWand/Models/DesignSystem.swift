import SwiftUI
import AppKit

// Token di "m4nifest0 Design", in un punto solo: le view usano questi nomi, mai valori
// scritti a mano. I nomi seguono quelli del design system (surface-0 → surface0).

/// Colore di un token nei due aspetti. Il design system definisce solo quello scuro: i
/// valori chiari sono derivati, con gli stessi ruoli e contrasti AA (vedi DesignSystemTests).
struct ColorToken {
    let light: UInt32
    let dark: UInt32

    var color: Color { Color(nsColor: nsColor()) }

    /// Con "Aumenta contrasto" attivo in macOS si usa `highContrast`, se indicato.
    func color(highContrast: ColorToken) -> Color { Color(nsColor: nsColor(highContrast: highContrast)) }

    private func nsColor(highContrast: ColorToken? = nil) -> NSColor {
        NSColor(name: nil) { appearance in
            let match = appearance.bestMatch(from: [
                .aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua
            ])
            let isDark = match == .darkAqua || match == .accessibilityHighContrastDarkAqua
            let isHighContrast = match == .accessibilityHighContrastAqua || match == .accessibilityHighContrastDarkAqua
            let token = isHighContrast ? (highContrast ?? self) : self
            return NSColor(hex: isDark ? token.dark : token.light)
        }
    }

    static let surface0 = ColorToken(light: 0xF4F7F9, dark: 0x0F1419)
    static let surface1 = ColorToken(light: 0xFFFFFF, dark: 0x1A2129)
    static let surface2 = ColorToken(light: 0xE6ECF1, dark: 0x242D38)
    static let ink = ColorToken(light: 0x0F1419, dark: 0xE6EDF3)
    static let inkMuted = ColorToken(light: 0x4F5D6B, dark: 0x8B98A5)
    static let inkOnAccent = ColorToken(light: 0xFFFFFF, dark: 0x0F1419)
    static let border = ColorToken(light: 0xD3DCE4, dark: 0x2D3844)
    static let borderStrong = ColorToken(light: 0x64748B, dark: 0x64748B)
    static let accent = ColorToken(light: 0x0F766E, dark: 0x2DD4BF)
    static let success = ColorToken(light: 0x166534, dark: 0x4ADE80)
    static let warning = ColorToken(light: 0x854D0E, dark: 0xFBBF24)
    static let danger = ColorToken(light: 0xB91C1C, dark: 0xF87171)
}

private extension NSColor {
    convenience init(hex: UInt32) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

enum Palette {
    /// Sfondo della finestra.
    static let surface0 = ColorToken.surface0.color
    /// Card, pannelli e sidebar.
    static let surface1 = ColorToken.surface1.color
    /// Passaggio del mouse, etichette, tracce dei grafici.
    static let surface2 = ColorToken.surface2.color
    static let ink = ColorToken.ink.color
    static let inkMuted = ColorToken.inkMuted.color(highContrast: .ink)
    static let inkOnAccent = ColorToken.inkOnAccent.color
    /// Solo separatori e contorni decorativi: per i controlli c'è `borderStrong`.
    static let border = ColorToken.border.color(highContrast: .borderStrong)
    static let borderStrong = ColorToken.borderStrong.color
    static let accent = ColorToken.accent.color
    // Colori di stato: sempre insieme a un'icona o a un testo, mai da soli.
    static let success = ColorToken.success.color
    static let warning = ColorToken.warning.color
    static let danger = ColorToken.danger.color
}

enum Spacing {
    static let space1: CGFloat = 4
    static let space2: CGFloat = 8
    static let space3: CGFloat = 12
    static let space4: CGFloat = 16
    static let space5: CGFloat = 24
    static let space6: CGFloat = 32
}

enum Radius {
    static let sm: CGFloat = 6
    static let md: CGFloat = 12
    static let lg: CGFloat = 18
}

/// Font di sistema per titoli e numeri, come nel resto di macOS; JetBrains Mono per i percorsi.
enum Typography {
    /// Il numero più importante della schermata.
    static let display = Font.system(size: 44, weight: .bold)
    static let headingMd = Font.system(size: 22, weight: .bold)
    static let headingSm = Font.system(size: 16, weight: .semibold)
    static let headingXs = Font.system(size: 13, weight: .semibold)
    /// Dimensioni e altri valori: cifre della stessa larghezza, così si incolonnano.
    static let value = Font.system(size: 13, weight: .medium).monospacedDigit()
    static let path = mono(size: 12)
    static let bodySm = Font.system(size: 13)
    static let caption = Font.system(size: 12)

    static let monoFontName = "JetBrainsMono-Regular"

    /// Il font è nel bundle dell'app: con `swift run` e nei test manca, e si usa il
    /// monospace di sistema.
    private static func mono(size: CGFloat) -> Font {
        guard NSFont(name: monoFontName, size: size) != nil else {
            return .system(size: size, design: .monospaced)
        }
        return .custom(monoFontName, fixedSize: size)
    }
}

extension View {
    /// Riquadro su `surface1`: si stacca dallo sfondo per il colore, senza bordi né ombre.
    func card(padding: CGFloat = Spacing.space4, radius: CGFloat = Radius.lg) -> some View {
        self.padding(padding).modifier(SurfaceModifier(border: nil, radius: radius))
    }

    /// Contenitore di elenchi e stati vuoti: taglia agli angoli le righe che lo riempiono.
    func panel() -> some View {
        clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
            .modifier(SurfaceModifier(border: nil, radius: Radius.lg))
    }

    /// Avviso con il bordo del colore di stato.
    func banner(_ color: Color) -> some View {
        padding(Spacing.space3).modifier(SurfaceModifier(border: color, radius: Radius.md))
    }

    func badge(_ color: Color) -> some View {
        foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Palette.surface2, in: RoundedRectangle(cornerRadius: Radius.sm))
    }

    /// Sfondo e colori del testo di una finestra o di un foglio.
    func designSurface() -> some View {
        scrollContentBackground(.hidden)
            .foregroundStyle(Palette.ink, Palette.inkMuted)
            .background(Palette.surface0)
    }
}

private struct SurfaceModifier: ViewModifier {
    @Environment(\.colorSchemeContrast) private var contrast
    let border: Color?
    let radius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        // Con "Aumenta contrasto" il solo colore di sfondo non basta a distinguere i riquadri.
        let outline = border ?? (contrast == .increased ? Palette.borderStrong : .clear)
        content
            .background(Palette.surface1, in: shape)
            .overlay(shape.strokeBorder(outline).allowsHitTesting(false))
    }
}

/// Azione principale della schermata. `.borderedProminent` scrive sempre in bianco, che
/// sull'accento chiaro non si legge: qui il testo ha il colore adatto all'accento.
struct PrimaryButtonStyle: ButtonStyle {
    let accent: AccentTheme
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.controlSize) private var controlSize

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .fontWeight(.semibold)
            .foregroundStyle(accent.onColor)
            .padding(.horizontal, controlSize == .large ? Spacing.space4 : Spacing.space3)
            .padding(.vertical, controlSize == .large ? 7 : 4)
            .background(accent.color, in: Capsule())
            .contentShape(Capsule())
            .contentShape(.focusEffect, Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
    }
}
