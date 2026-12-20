import SwiftUI

/// Shown when a finished search found no headword with the typed prefix.
/// For a description (2+ words) it says no definition fits instead.
struct NoResultsView: View {
    let query: String
    var isDescription = false

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            Text("“\(query)”")
                .font(.lugat(.displayBold, 28, relativeTo: .title))
                .foregroundStyle(Color.ink)
            if isDescription {
                Text("Bu tarife uyan bir kelime bulunamadı.")
                    .font(.lugat(.text, 17))
                    .foregroundStyle(Color.ink)
                hint("Başka kelimelerle tarif etmeyi deneyin: üzüntüden ağlamak")
            } else {
                Text("Sözlükte bu harflerle başlayan bir kelime yok.")
                    .font(.lugat(.text, 17))
                    .foregroundStyle(Color.ink)
                hint("Şapkalı harfleri yazmanız gerekmez: aciz → âciz")
                hint("Kelimeyi hatırlamıyorsanız anlamını yazın: kalpte oluşan duygular")
            }
            OrnamentDivider().padding(.top, DesignTokens.Spacing.sm)
        }
        .padding(.horizontal, DesignTokens.Spacing.page)
        .padding(.top, DesignTokens.Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(.lugat(.textItalic, 15, relativeTo: .subheadline))
            .foregroundStyle(Color.lead)
    }
}

#Preview {
    NoResultsView(query: "kitapx").screenCanvas()
}
