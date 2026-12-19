import SwiftUI

/// Owns navigation. A complication opens `lugat://kelime/<word>`, which
/// replaces the stack with that word's entry.
struct WatchRootView: View {
    @State private var path: [WatchRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            WatchHomeView()
                .navigationDestination(for: WatchRoute.self) { route in
                    switch route {
                    case .entry(let word): WatchEntryView(headword: word)
                    case .search: WatchSearchView()
                    case .favorites: WatchFavoritesView()
                    }
                }
        }
        .tint(WatchPalette.cherry)
        .onOpenURL { url in
            guard let word = DeepLink.headword(from: url) else { return }
            path = [.entry(word)]
        }
    }
}
