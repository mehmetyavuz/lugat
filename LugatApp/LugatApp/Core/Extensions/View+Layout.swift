import SwiftUI

extension EnvironmentValues {
    /// The headword open in the iPad detail column, if any. Rows for it in
    /// the sidebar carry the selection mark. Nil on iPhone.
    @Entry var selectedHeadword: String?
}

extension View {
    /// Sets reading pages to a book's measure: the iPhone page margin in
    /// compact width and on a page of the open book; in regular width (iPad's
    /// detail column) at most 620 pt, centered, with wider margins.
    func readingMeasure() -> some View {
        modifier(ReadingMeasure())
    }

    /// Marks the row for `word` when it is open in the iPad detail column: a
    /// 2 pt cherry rule in the left margin, without reflowing the row.
    func selectionMark(for word: String) -> some View {
        modifier(SelectionMark(word: word))
    }
}

private struct ReadingMeasure: ViewModifier {
    @Environment(\.usesWidePage) private var usesWidePage

    func body(content: Content) -> some View {
        if usesWidePage {
            content
                .frame(maxWidth: ReadingMeasure.width, alignment: .leading)
                .padding(.horizontal, 36)
                .frame(maxWidth: .infinity)
        } else {
            content
                .padding(.horizontal, DesignTokens.Spacing.page)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    static let width: CGFloat = 620
}

private struct SelectionMark: ViewModifier {
    let word: String
    @Environment(\.selectedHeadword) private var selected

    func body(content: Content) -> some View {
        let isSelected = selected == word
        content
            .overlay(alignment: .leading) {
                if isSelected {
                    Rectangle()
                        .fill(Color.cherry)
                        .frame(width: 2)
                        .padding(.vertical, 10)
                        .offset(x: -12)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
