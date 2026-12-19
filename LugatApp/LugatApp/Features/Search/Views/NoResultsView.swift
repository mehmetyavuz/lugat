import SwiftUI

/// Shown when a finished search found no headword with the typed prefix.
struct NoResultsView: View {
    let query: String

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            Text("“\(query)”")
                .font(.lugat(.displayBold, 28, relativeTo: .title))
                .foregroundStyle(Color.ink)
            Text("Sözlükte bu harflerle başlayan bir kelime yok.")
                .font(.lugat(.text, 17))
                .foregroundStyle(Color.ink)
            Text("Şapkalı harfleri yazmanız gerekmez: aciz → âciz")
                .font(.lugat(.textItalic, 15, relativeTo: .subheadline))
                .foregroundStyle(Color.lead)
            OrnamentDivider().padding(.top, DesignTokens.Spacing.sm)
        }
        .padding(.horizontal, DesignTokens.Spacing.page)
        .padding(.top, DesignTokens.Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

#Preview {
    NoResultsView(query: "kitapx").screenCanvas()
}
