import SwiftUI

@main
struct LugatWatchApp: App {
    @State private var favoritesStore: FavoritesStore
    @State private var historyStore: HistoryStore
    /// Syncs favorites and history with the iPhone app.
    @State private var sync: UserDataSync
    @State private var model = WatchModel()

    init() {
        let favorites = FavoritesStore()
        let history = HistoryStore()
        let sync = UserDataSync(favorites: favorites, history: history)
        sync.start()
        _favoritesStore = State(initialValue: favorites)
        _historyStore = State(initialValue: history)
        _sync = State(initialValue: sync)
    }

    var body: some Scene {
        WindowGroup {
            WatchRootView()
                .environment(favoritesStore)
                .environment(historyStore)
                .environment(model)
        }
    }
}
