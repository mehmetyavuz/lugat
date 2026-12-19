import SwiftUI

/// The reading experience for a headword: every homograph rendered as a
/// printed entry — header, numbered meanings with examples, compounds, and
/// proverbs — on paper, with an ink share button at the foot of the page.
struct EntryDetailView: View {
    let headword: String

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
                ToolbarItem(placement: .topBarTrailing) { favoriteButton }
                ToolbarItem(placement: .topBarTrailing) {
                    if case .loaded = model.phase {
                        ShareLink(item: model.shareText(for: headword)) {
                            Image(systemName: "square.and.arrow.up")
                        }
                        .accessibilityLabel("Paylaş")
                    }
                }
            }
            .task(id: headword) {
                await model.load(headword: headword, repository: repository)
                if case .loaded = model.phase {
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
                    DoubleRule()
                    ForEach(Array(entries.enumerated()), id: \.element.entry.id) { index, entry in
                        if index > 0 { OrnamentDivider() }
                        EntrySectionView(
                            entry: entry,
                            homographNumber: entries.count > 1 ? index + 1 : nil
                        )
                    }
                    ShareLink(item: model.shareText(for: headword)) {
                        Text("PAYLAŞ")
                    }
                    .buttonStyle(.ink)
                    .padding(.top, DesignTokens.Spacing.sm)
                }
                .padding(.horizontal, DesignTokens.Spacing.page)
                .padding(.bottom, DesignTokens.Spacing.xxl)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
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
