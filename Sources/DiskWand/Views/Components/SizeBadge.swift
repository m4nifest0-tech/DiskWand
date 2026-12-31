import SwiftUI

struct SizeBadge: View {
    let bytes: Int64

    var body: some View {
        Text(bytes.formattedFileSize)
            .font(Typography.value)
            .foregroundStyle(Palette.inkMuted)
    }
}
