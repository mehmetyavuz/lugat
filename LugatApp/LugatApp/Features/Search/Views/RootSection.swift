import SwiftUI

/// Shown instead of `NoResultsView` when the typed word starts no headword but
/// is an inflection of one ("kitaplarımızdan" → "kitap").
struct RootSection: View {
    let roots: [String]
    let typed: String
    let open: (String) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SectionHead(title: Self.title(for: roots))
                Text("“\(typed)”")
                    .font(.lugat(.displayBold, 20, relativeTo: .title3))
                    .foregroundStyle(Color.ink)
                    .padding(.top, DesignTokens.Spacing.md)
                    .accessibilityHidden(true)
                ForEach(roots.prefix(3), id: \.self) { root in
                    RootRow(root: root, typed: typed, isOneOfSeveral: roots.count > 1, open: open)
                }
                Text("Bu harflerle başlayan başka kelime yok.")
                    .font(.lugat(.textItalic, 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.lead)
                    .padding(.top, DesignTokens.Spacing.lg)
            }
            .padding(.horizontal, DesignTokens.Spacing.page)
            .padding(.top, DesignTokens.Spacing.xl)
        }
        .scrollDismissesKeyboard(.immediately)
    }

    /// "Sözlük biçimi", or "Olası sözlük biçimleri" for several roots.
    static func title(for roots: [String]) -> String {
        roots.count > 1 ? "Olası sözlük biçimleri" : "Sözlük biçimi"
    }
}

#Preview {
    RootSection(roots: ["kitap"], typed: "kitaplarımızdan") { _ in }.screenCanvas()
}
