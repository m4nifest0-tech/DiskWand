import Foundation
import Testing
@testable import DiskWand

struct DesignSystemTests {
    private static let surfaces: [ColorToken] = [.surface0, .surface1, .surface2]

    private func luminance(_ hex: UInt32) -> Double {
        let channels = [hex >> 16, hex >> 8, hex].map { value -> Double in
            let channel = Double(value & 0xFF) / 255
            return channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]
    }

    private func contrast(_ first: UInt32, _ second: UInt32) -> Double {
        let values = [luminance(first), luminance(second)].sorted()
        return (values[1] + 0.05) / (values[0] + 0.05)
    }

    @Test func textIsReadableOnEverySurface() {
        for text in [ColorToken.ink, .inkMuted, .accent, .success, .warning, .danger] {
            for surface in Self.surfaces {
                #expect(contrast(text.light, surface.light) >= 4.5)
                #expect(contrast(text.dark, surface.dark) >= 4.5)
            }
        }
    }

    @Test func textOnAccentIsReadable() {
        #expect(contrast(ColorToken.inkOnAccent.light, ColorToken.accent.light) >= 4.5)
        #expect(contrast(ColorToken.inkOnAccent.dark, ColorToken.accent.dark) >= 4.5)
    }

    @Test func controlOutlinesStandOutFromPanels() {
        for surface in [ColorToken.surface0, .surface1] {
            #expect(contrast(ColorToken.borderStrong.light, surface.light) >= 3)
            #expect(contrast(ColorToken.borderStrong.dark, surface.dark) >= 3)
        }
    }
}
