import SwiftUI

/// Autocomplete results styled as a dictionary page: a running head with the
/// first and last word, then numbered rows with the typed prefix in black.
/// When the query is an inflection, its dictionary form comes first ("bk. kitap").
struct SuggestionsList: View {
    let suggestions: [String]
    /// The trimmed query the suggestions answer; its length sets the bold prefix.
    let query: String
    /// Headwords the query is an inflection of (see `RootFinder`).
    var roots: [String] = []
    /// Headwords found from the query read as a description, shown last.
    var reverseHits: [DefinitionHit] = []
    var reverseIsWeak = false
    let open: (String) -> Void

    var body: some View {
        List {
            if !roots.isEmpty {
                SectionHead(title: RootSection.title(for: roots))
                    .padding(.top, DesignTokens.Spacing.md)
                    .listRowInsets(rowInsets)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                ForEach(roots.prefix(3), id: \.self) { root in
                    RootRow(root: root, typed: query, isOneOfSeveral: roots.count > 1, open: open)
                        .listRowInsets(rowInsets)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            }

            runningHead
                .listRowInsets(rowInsets)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            ForEach(Array(suggestions.enumerated()), id: \.element) { index, word in
                Button { open(word) } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        highlighted(word)
                        Spacer(minLength: DesignTokens.Spacing.sm)
                        Text("\(index + 1)")
                            .font(.lugat(.text, 13, relativeTo: .footnote))
                            .foregroundStyle(Color.lead)
                            .accessibilityHidden(true)
                    }
                    .padding(.top, DesignTokens.Spacing.md)
                    .frame(minHeight: 50, alignment: .bottom)
                }
                .buttonStyle(.row)
                .leaderBelow()
                .selectionMark(for: word)
                .listRowInsets(rowInsets)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }

            if !reverseHits.isEmpty {
                reverseHead
                    .padding(.top, suggestions.isEmpty ? DesignTokens.Spacing.xl : DesignTokens.Spacing.xxl)
                    .listRowInsets(rowInsets)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                ForEach(reverseHits) { hit in
                    ReverseRow(hit: hit, open: open)
                        .listRowInsets(rowInsets)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.immediately)
    }

    /// "ANLAMINA GÖRE · 7 SONUÇ", or "YAKIN ANLAMLAR" with a note when no
    /// definition fits the description well.
    private var reverseHead: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            SectionHead(title: reverseIsWeak ? "Yakın anlamlar" : "Anlamına göre") {
                Text("\(reverseHits.count) SONUÇ")
                    .smallCapsLabel()
                    .accessibilityHidden(true)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(reverseIsWeak ? "Yakın anlamlar" : "Anlamına göre"), \(reverseHits.count) sonuç")
            .accessibilityAddTraits(.isHeader)
            if reverseIsWeak {
                Text("Tarife tam uyan kelime yok; en yakınları bunlar.")
                    .font(.lugat(.textItalic, 15, relativeTo: .subheadline))
                    .foregroundStyle(Color.lead)
            }
        }
    }

    private var rowInsets: EdgeInsets {
        EdgeInsets(top: 0, leading: DesignTokens.Spacing.page, bottom: 0, trailing: DesignTokens.Spacing.page)
    }

    @ViewBuilder
    private var runningHead: some View {
        if let first = suggestions.first, let last = suggestions.last {
            VStack(spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(first == last ? first : "\(first) — \(last)")
                        .font(.lugat(.displayBold, 15, relativeTo: .subheadline))
                        .foregroundStyle(Color.ink)
                        .lineLimit(1)
                    Spacer()
                    Text("\(TurkishText.upper(String(first.prefix(1)))) · \(suggestions.count) SONUÇ")
                        .smallCapsLabel()
                }
                DoubleRule()
            }
            .padding(.top, DesignTokens.Spacing.md)
            .accessibilityElement(children: .combine)
        }
    }

    /// The word with its first `query.count` letters in Black and the rest in
    /// Medium lead, like a thumb-indexed page highlighting the search.
    private func highlighted(_ word: String) -> Text {
        let split = word.index(word.startIndex, offsetBy: min(query.count, word.count))
        let typed = Text(word[..<split])
            .font(.lugat(.displayBlack, 24, relativeTo: .title2))
            .foregroundStyle(Color.ink)
        let rest = Text(word[split...])
            .font(.suggestion)
            .foregroundStyle(Color.lead)
        return Text("\(typed)\(rest)")
    }
}
