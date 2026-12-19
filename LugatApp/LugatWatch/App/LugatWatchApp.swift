import SwiftUI

@main
struct LugatWatchApp: App {
    @State private var favoritesStore = FavoritesStore()
    @State private var historyStore = HistoryStore()
    @State private var model = WatchModel()

    var body: some Scene {
        WindowGroup {
            WatchRootView()
                .environment(favoritesStore)
                .environment(historyStore)
                .environment(model)
        }
    }
}
