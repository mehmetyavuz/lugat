import Foundation
import Observation
import SwiftData

/// The single owner of favorites persistence. Views observe this and call its
/// methods; they never touch `ModelContext` directly.
@MainActor
@Observable
final class FavoritesStore {
    /// Favorites, most-recently-added first.
    private(set) var favorites: [FavoriteWord] = []

    private let container: ModelContainer
    private var headwords: Set<String> = []

    init(inMemory: Bool = false) {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: inMemory)
        if let container = try? ModelContainer(for: FavoriteWord.self, configurations: configuration) {
            self.container = container
        } else {
            // Never crash the app over persistence — fall back to memory.
            self.container = try! ModelContainer(
                for: FavoriteWord.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true)
            )
        }
        reload()
    }

    private var context: ModelContext { container.mainContext }

    func isFavorite(_ headword: String) -> Bool {
        headwords.contains(headword)
    }

    /// Adds the word if absent, removes it if present.
    func toggle(_ headword: String) {
        if headwords.contains(headword) {
            remove(headword)
        } else {
            context.insert(FavoriteWord(headword: headword))
            persist()
        }
    }

    func remove(_ headword: String) {
        let descriptor = FetchDescriptor<FavoriteWord>(
            predicate: #Predicate { $0.headword == headword }
        )
        if let existing = try? context.fetch(descriptor).first {
            context.delete(existing)
            persist()
        }
    }

    func remove(at offsets: IndexSet) {
        for index in offsets where favorites.indices.contains(index) {
            context.delete(favorites[index])
        }
        persist()
    }

    private func persist() {
        try? context.save()
        reload()
    }

    private func reload() {
        let descriptor = FetchDescriptor<FavoriteWord>(
            sortBy: [SortDescriptor(\.addedAt, order: .reverse)]
        )
        favorites = (try? context.fetch(descriptor)) ?? []
        headwords = Set(favorites.map(\.headword))
    }
}
