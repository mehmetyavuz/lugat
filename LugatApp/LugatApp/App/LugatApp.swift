import SwiftUI

@main
struct LugatApp: App {
    // UI tests pass "-uitesting" for isolated, in-memory user-data stores.
    private static var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains("-uitesting")
    }

    @State private var favoritesStore = FavoritesStore(inMemory: LugatApp.isUITesting)
    @State private var historyStore = HistoryStore(inMemory: LugatApp.isUITesting)

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(favoritesStore)
                .environment(historyStore)
        }
    }
}
