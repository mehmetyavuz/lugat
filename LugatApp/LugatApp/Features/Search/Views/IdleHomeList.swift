import SwiftUI

/// The home screen's body while nothing is typed: word of the day, favorites,
/// history, and a colophon with the entry count.
struct IdleHomeList: View {
    let wordOfTheDay: DailyWord?
    let entryCount: Int?
    let open: (String) -> Void

    @Environment(FavoritesStore.self) private var favorites
    @Environment(HistoryStore.self) private var history
    @State private var showClearHistoryConfirmation = false

    var body: some View {
        List {
            card
                .padding(.top, DesignTokens.Spacing.md)
                .listRowInsets(rowInsets)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            // Teaches the reverse dictionary: a description finds the word.
            Text("Kelime aklınıza gelmiyorsa anlamını yazın ya da söyleyin.")
                .font(.lugat(.textItalic, 15, relativeTo: .subheadline))
                .foregroundStyle(Color.lead)
                .padding(.top, DesignTokens.Spacing.sm)
                .padding(.bottom, DesignTokens.Spacing.md)
                .plainRow(rowInsets)

            if !favorites.favorites.isEmpty {
                SectionHead(title: "Favoriler")
                    .padding(.top, DesignTokens.Spacing.md)
                    .plainRow(rowInsets)
                ForEach(favorites.favorites, id: \.headword) { favorite in
                    wordRow(favorite.headword)
                }
                .onDelete { favorites.remove(at: $0) }
            }

            if !history.entries.isEmpty {
                SectionHead(title: "Geçmiş") {
                    Button("Temizle") { showClearHistoryConfirmation = true }
                        .font(.lugat(.textItalic, 15, relativeTo: .subheadline))
                        .foregroundStyle(Color.cherry)
                        .buttonStyle(.plain)
                        .frame(minHeight: DesignTokens.minTapHeight)
                }
                .padding(.top, DesignTokens.Spacing.md)
                .plainRow(rowInsets)
                ForEach(history.entries, id: \.headword) { entry in
                    wordRow(entry.headword)
                }
                .onDelete { history.remove(at: $0) }
            }

            colophon
                .padding(.vertical, DesignTokens.Spacing.xl)
                .plainRow(rowInsets)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.immediately)
        .confirmationDialog(
            "Geçmiş temizlensin mi?",
            isPresented: $showClearHistoryConfirmation,
            titleVisibility: .visible
        ) {
            Button("Geçmişi temizle", role: .destructive) { history.clear() }
            Button("Vazgeç", role: .cancel) {}
        }
    }

    private var rowInsets: EdgeInsets {
        EdgeInsets(top: 0, leading: DesignTokens.Spacing.page, bottom: 0, trailing: DesignTokens.Spacing.page)
    }

    @ViewBuilder
    private var card: some View {
        if let wordOfTheDay {
            Button { open(wordOfTheDay.word) } label: {
                WordOfTheDayCard(word: wordOfTheDay)
            }
            .buttonStyle(.row)
            .selectionMark(for: wordOfTheDay.word)
        } else {
            WordOfTheDayCard(word: .placeholder)
                .redacted(reason: .placeholder)
        }
    }

    private func wordRow(_ word: String) -> some View {
        Button { open(word) } label: {
            Text(word)
                .font(.wordRow)
                .foregroundStyle(Color.ink)
                .frame(minHeight: DesignTokens.minTapHeight)
        }
        .buttonStyle(.row)
        .leaderBelow()
        .selectionMark(for: word)
        .listRowInsets(rowInsets)
        .listRowBackground(Color.canvas)
        .listRowSeparator(.hidden)
    }

    private var colophon: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            OrnamentDivider()
            if let entryCount {
                Text("\(entryCount.formatted(.number.locale(Locale(identifier: "tr_TR")))) MADDE · ÇEVRİMDIŞI")
                    .smallCapsLabel()
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private extension View {
    func plainRow(_ insets: EdgeInsets) -> some View {
        listRowInsets(insets)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}
