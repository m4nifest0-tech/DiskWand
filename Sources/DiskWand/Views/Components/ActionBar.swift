import SwiftUI

extension View {
    /// Barra flottante in fondo a un elenco: cosa è selezionato e cosa si può fare.
    /// L'elenco ci scorre sotto, ma l'ultima riga resta raggiungibile.
    func actionBar<Actions: View>(
        isVisible: Bool,
        summary: String,
        @ViewBuilder actions: () -> Actions
    ) -> some View {
        let buttons = actions()
        return safeAreaInset(edge: .bottom, spacing: 0) {
            if isVisible {
                HStack(spacing: Spacing.space2) {
                    Text(summary)
                        .font(Typography.headingXs)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                    Spacer(minLength: Spacing.space4)
                    buttons
                }
                .controlSize(.large)
                .padding(.leading, 20)
                .padding([.vertical, .trailing], Spacing.space2)
                .floatingGlass()
                .frame(maxWidth: 640)
                .padding(Spacing.space3)
            }
        }
    }

    /// Pulsante della barra degli strumenti che ripete l'analisi; mentre lavora mostra l'avanzamento.
    func scanToolbar(_ title: String, isBusy: Bool, action: @escaping () -> Void) -> some View {
        toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: action) {
                    if isBusy {
                        ProgressView().controlSize(.small)
                    } else {
                        Label(title, systemImage: "arrow.clockwise")
                    }
                }
                .disabled(isBusy)
                .help(title)
                .accessibilityLabel(title)
            }
        }
    }

    /// Vetro di macOS 26 e successivi; prima, il materiale traslucido di sistema.
    @ViewBuilder
    func floatingGlass() -> some View {
        if #available(macOS 26.0, *) {
            glassEffect(.regular, in: Capsule())
        } else {
            background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Palette.border).allowsHitTesting(false))
        }
    }
}
