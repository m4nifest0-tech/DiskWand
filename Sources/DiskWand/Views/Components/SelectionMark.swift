import SwiftUI

/// Casella di selezione delle righe: accento se selezionata, contorno se no.
struct SelectionMark: View {
    @EnvironmentObject private var settings: AppSettings
    let isSelected: Bool

    var body: some View {
        Image(systemName: isSelected ? "checkmark.square.fill" : "square")
            .foregroundStyle(isSelected ? settings.accentTheme.color : Palette.borderStrong)
    }
}
