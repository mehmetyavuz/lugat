import SwiftUI

/// Favorited words, most recent first; swipe to remove.
struct WatchFavoritesView: View {
    @Environment(FavoritesStore.self) private var favorites

    var body: some View {
        Group {
            if favorites.favorites.isEmpty {
                Text("Bir maddeyi favorilere eklediğinizde burada görünür.")
                    .font(.watchSerif(14, weight: .textItalic))
                    .foregroundStyle(WatchPalette.lead)
                    .padding(.horizontal, 4)
            } else {
                List {
                    ForEach(favorites.favorites) { favorite in
                        WatchWordRow(word: favorite.headword)
                            .listRowBackground(Color.clear)
                    }
                    .onDelete { favorites.remove(at: $0) }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("Favoriler")
    }
}
