import SwiftUI

/// Elenco diviso in riquadri, uno per gruppo. Le righe si creano solo quando servono, quindi
/// il riquadro non è un contenitore: ogni riga ne disegna la sua parte (vedi `groupedRow`).
struct GroupedScroll<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                content
            }
            .padding(.bottom, Spacing.space3)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Titolo di un gruppo, con la dimensione complessiva.
struct GroupHeader: View {
    let title: String
    let bytes: Int64

    var body: some View {
        HStack {
            Text(title)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Text(bytes.formattedFileSize)
                .monospacedDigit()
        }
        .font(Typography.headingXs)
        .foregroundStyle(Palette.inkMuted)
        .padding(.horizontal, Spacing.space4)
        .padding(.top, Spacing.space4)
        .padding(.bottom, 6)
    }
}

extension View {
    /// Riga di un riquadro: arrotonda solo gli angoli della prima e dell'ultima.
    func groupedRow(isFirst: Bool, isLast: Bool) -> some View {
        let top = isFirst ? Radius.lg : 0
        let bottom = isLast ? Radius.lg : 0
        return padding(.horizontal, Spacing.space4)
            .padding(.vertical, Spacing.space2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Palette.surface1,
                in: UnevenRoundedRectangle(
                    topLeadingRadius: top,
                    bottomLeadingRadius: bottom,
                    bottomTrailingRadius: bottom,
                    topTrailingRadius: top,
                    style: .continuous
                )
            )
            .overlay(alignment: .bottom) {
                if !isLast {
                    Divider()
                        .overlay(Palette.border)
                        .padding(.leading, Spacing.space4)
                        .allowsHitTesting(false)
                }
            }
    }
}
