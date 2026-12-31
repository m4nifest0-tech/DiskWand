import SwiftUI

/// Casella di selezione delle righe: accento se selezionata, contorno se no.
struct SelectionMark: View {
    @EnvironmentObject private var settings: AppSettings
    let isSelected: Bool

    var body: some View {
        SelectionMark(isSelected: isSelected)
            .foregroundStyle(isSelected ? settings.accentTheme.color : Palette.borderStrong)
    }
}
