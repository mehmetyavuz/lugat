import SwiftUI

/// The reading experience for a headword: every homograph rendered as a
/// printed entry — header, numbered meanings with examples, compounds, and
/// proverbs — on paper, with an ink share button at the foot of the page.
struct EntryDetailView: View {
    let headword: String
    /// A label above the page ("GÜNÜN KELİMESİ" when iPad opens on the word of the day).
    var kicker: String? = nil
    /// False for a page the app opened by itself, which the user didn't look up.
    var recordsHistory = true

    @Environment(\.dictionaryRepository) private var repository
    @Environment(FavoritesStore.self) private var favorites
    @Environment(HistoryStore.self) private var history
    @State private var model = EntryViewModel()

    var body: some View {
        content
            .screenCanvas()
            .navigationTitle(headword)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // The headword is set large on the page; keep the bar quiet.
                ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1) }
                // Two separate circular glass buttons, NOT a shared capsule: the
                // fixed spacer breaks iOS 26's automatic grouping. A shared
                // capsule flashes a drop shadow when the share sheet dismisses.
                ToolbarItem(placement: .topBarTrailing) { favoriteButton }
                if #available(iOS 26.0, *) {
                    ToolbarSpacer(.fixed, placement: .topBarTrailing)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if case .loaded(let entries) = model.phase, let card = ShareCard(entries: entries) {
                        ShareButton(items: { ShareCardRenderer.items(for: card) })
                            .accessibilityLabel("Kart olarak paylaş")
                    }
                }
            }
            .task(id: headword) {
                await model.load(headword: headword, repository: repository)
                if case .loaded = model.phase, recordsHistory {
                    history.record(headword)
                }
            }
    }

    private var favoriteButton: some View {
        let isFavorite = favorites.isFavorite(headword)
        return Button {
            favorites.toggle(headword)
        } label: {
            Image(systemName: isFavorite ? "star.fill" : "star")
                .foregroundStyle(isFavorite ? Color.cherry : Color.ink)
        }
        .keyboardShortcut("d", modifiers: .command)
        .accessibilityLabel(isFavorite ? "Favorilerden çıkar" : "Favorilere ekle")
        .sensoryFeedback(.impact, trigger: isFavorite)
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            ProgressView()
                .tint(.ink)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let entries):
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                        if let kicker { Text(kicker).smallCapsLabel() }
                        DoubleRule()
                    }
                    ForEach(Array(entries.enumerated()), id: \.element.entry.id) { index, entry in
                        if index > 0 { OrnamentDivider() }
                        EntrySectionView(
                            entry: entry,
                            homographNumber: entries.count > 1 ? index + 1 : nil
                        )
                    }
                    ShareButtons(card: ShareCard(entries: entries), text: model.shareText(for: headword))
                        .padding(.top, DesignTokens.Spacing.sm)
                }
                .padding(.bottom, DesignTokens.Spacing.xxl)
                .readingMeasure()
            }
            .scrollDismissesKeyboard(.immediately)
        case .notFound:
            PageMessage(
                title: "Kayıt bulunamadı",
                message: "“\(headword)” için sözlükte kayıt yok."
            )
        case .failed(let message):
            PageMessage(title: "Bir hata oluştu", message: message)
        }
    }
}
