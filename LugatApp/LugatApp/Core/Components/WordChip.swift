import SwiftUI

/// A tappable word on a sheet of paper, used for compound words.
struct WordChip: View {
    let word: String

    var body: some View {
        Text(word)
            .font(.lugat(.text, 16, relativeTo: .callout))
            .foregroundStyle(Color.ink)
            .padding(.horizontal, DesignTokens.Spacing.md)
            .frame(minHeight: DesignTokens.minTapHeight)
            .background(Color.page, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.chip))
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.chip)
                    .strokeBorder(Color.ink, lineWidth: 1)
            )
            .contentShape(.rect)
    }
}

#Preview {
    WordChip(word: "kitap kurdu").padding().screenCanvas()
}
