import SwiftUI

/// One word: the headword, its origin, numbered meanings with the first
/// example of each, and a favorite button. Viewing it records history.
struct WatchEntryView: View {
    let headword: String

    @Environment(WatchModel.self) private var model
    @Environment(FavoritesStore.self) private var favorites
    @Environment(HistoryStore.self) private var history
    @State private var viewModel = EntryViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                switch viewModel.phase {
                case .loading:
                    ProgressView()
                        .frame(maxWidth: .infinity)
                case .notFound:
                    message("“\(headword)” sözlükte bulunamadı.")
                case .failed(let error):
                    message(error)
                case .loaded(let entries):
                    ForEach(entries, id: \.entry.id) { detail in
                        WatchEntrySection(detail: detail)
                    }
                    favoriteButton
                        .padding(.top, 4)
                }
            }
            .padding(.horizontal, 4)
        }
        .task(id: headword) {
            await viewModel.load(headword: headword, repository: model.repository)
            if case .loaded = viewModel.phase { history.record(headword) }
        }
    }

    private var favoriteButton: some View {
        let isFavorite = favorites.isFavorite(headword)
        return Button {
            favorites.toggle(headword)
        } label: {
            Label(isFavorite ? "Favorilerde" : "Favorilere ekle",
                  systemImage: isFavorite ? "star.fill" : "star")
                .font(.watchSerif(15, weight: .textSemibold))
                .foregroundStyle(isFavorite ? WatchPalette.cherry : WatchPalette.ink)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(Color.white.opacity(0.14), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func message(_ text: String) -> some View {
        Text(text)
            .font(.watchSerif(15, weight: .textItalic))
            .foregroundStyle(WatchPalette.lead)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
