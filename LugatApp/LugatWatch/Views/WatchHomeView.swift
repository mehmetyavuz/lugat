import SwiftUI

/// The main list: today's word, Favorites, Search, then recently viewed
/// words. The Digital Crown scrolls past the first screen.
struct WatchHomeView: View {
    @Environment(WatchModel.self) private var model
    @Environment(FavoritesStore.self) private var favorites
    @Environment(HistoryStore.self) private var history

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                if let word = model.wordOfTheDay {
                    NavigationLink(value: WatchRoute.entry(word.word)) {
                        WatchWordOfTheDayContent(word: word, wordSize: 24, definitionLines: 3)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Maddeyi açar")
                }

                NavigationLink(value: WatchRoute.favorites) {
                    HStack {
                        Text("Favoriler")
                        Spacer()
                        Text("\(favorites.favorites.count)")
                            .foregroundStyle(WatchPalette.lead)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(WatchPalette.lead)
                    }
                    .font(.watchSerif(16, weight: .textSemibold))
                    .foregroundStyle(WatchPalette.ink)
                    .frame(minHeight: 40)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay(alignment: .bottom) { DottedRule(color: WatchPalette.leader) }

                NavigationLink(value: WatchRoute.search) {
                    Label("Ara", systemImage: "magnifyingglass")
                        .font(.watchSerif(16, weight: .textSemibold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(WatchPalette.cherry, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.vertical, 4)

                if !history.entries.isEmpty {
                    Text("SON BAKILANLAR")
                        .font(.watchSerif(9.5, weight: .textSemibold, relativeTo: .caption2))
                        .tracking(1.3)
                        .foregroundStyle(WatchPalette.lead)
                        .padding(.top, 6)
                    ForEach(history.entries.prefix(10)) { entry in
                        WatchWordRow(word: entry.headword)
                    }
                }
            }
            .padding(.horizontal, 4)
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Text("Lügat")
                    .font(.watchSerif(17, weight: .textSemibold, relativeTo: .headline))
                    .foregroundStyle(WatchPalette.cherry)
            }
        }
        .task { await model.loadWordOfTheDay() }
    }
}
