import SwiftUI

@main
struct LugatApp: App {
    // UI tests pass "-uitesting" for isolated, in-memory user-data stores.
    private static var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains("-uitesting")
    }

    @State private var favoritesStore: FavoritesStore
    @State private var historyStore: HistoryStore
    /// Syncs favorites and history with the Apple Watch app (off in UI tests).
    @State private var sync: UserDataSync?

    init() {
        let favorites = FavoritesStore(inMemory: Self.isUITesting)
        let history = HistoryStore(inMemory: Self.isUITesting)
        _favoritesStore = State(initialValue: favorites)
        _historyStore = State(initialValue: history)
        if !Self.isUITesting {
            let sync = UserDataSync(favorites: favorites, history: history)
            sync.start()
            _sync = State(initialValue: sync)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(favoritesStore)
                .environment(historyStore)
        }
    }
}
