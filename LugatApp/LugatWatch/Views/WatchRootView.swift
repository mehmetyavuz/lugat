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
        #if DEBUG
        // App Store screenshots: `-openWord <word>` opens that entry at
        // launch (the watch simulator can't open lugat:// links).
        .onAppear {
            if let word = UserDefaults.standard.string(forKey: "openWord") {
                path = [.entry(word)]
            }
        }
        #endif
    }
}
