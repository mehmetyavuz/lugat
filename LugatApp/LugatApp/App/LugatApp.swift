import SwiftUI

@main
struct LugatApp: App {
    // UI tests pass "-uitesting" for an isolated, in-memory favorites store.
    @State private var favoritesStore = FavoritesStore(
        inMemory: ProcessInfo.processInfo.arguments.contains("-uitesting")
    )

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(favoritesStore)
        }
    }
}
