import SwiftUI

/// The reading experience for a headword: every homograph rendered with its
/// header, meanings (with examples and authors), compounds, and proverbs.
struct EntryDetailView: View {
    let headword: String

    @Environment(\.dictionaryRepository) private var repository
    @Environment(FavoritesStore.self) private var favorites
    @Environment(HistoryStore.self) private var history
    @State private var model = EntryViewModel()

    var body: some View {
        content
            .navigationTitle(headword)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        favorites.toggle(headword)
                    } label: {
                        Image(systemName: favorites.isFavorite(headword) ? "star.fill" : "star")
                    }
                    .tint(.accentColor)
                    .accessibilityLabel(favorites.isFavorite(headword) ? "Favorilerden çıkar" : "Favorilere ekle")
                    .sensoryFeedback(.impact, trigger: favorites.isFavorite(headword))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if case .loaded = model.phase {
                        ShareLink(item: model.shareText(for: headword)) {
                            Image(systemName: "square.and.arrow.up")
                        }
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

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let entries):
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    ForEach(Array(entries.enumerated()), id: \.element.entry.id) { index, entry in
                        EntrySectionView(
                            entry: entry,
                            homographNumber: entries.count > 1 ? index + 1 : nil
                        )
                        .cardSurface()
                    }
                }
                .padding(DesignTokens.Spacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .screenCanvas()
            .scrollContentBackground(.hidden)
        case .notFound:
            ContentUnavailableView(
                "Kayıt bulunamadı",
                systemImage: "questionmark.circle",
                description: Text("“\(headword)” için sözlükte kayıt yok.")
            )
        case .failed(let message):
            ContentUnavailableView(
                "Hata",
                systemImage: "exclamationmark.triangle",
                description: Text(message)
            )
        }
    }
}
