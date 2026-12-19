import Foundation
import Observation
import SwiftData

/// The single owner of favorites persistence. Views observe this and call its
/// methods; they never touch `ModelContext` directly.
@MainActor
@Observable
final class FavoritesStore {
    /// Favorites, most-recently-added first. Tombstones are not included.
    private(set) var favorites: [FavoriteWord] = []

    /// Called after every local change (not after a merge), so the sync
    /// service can send the new state to the other device.
    @ObservationIgnored var onLocalChange: (() -> Void)?

    private let container: ModelContainer
    private var headwords: Set<String> = []

    init(inMemory: Bool = false) {
        // A distinct store file per model: two containers sharing the default
        // `default.store` would each define only their own table, so the other's
        // saves fail with "no such table".
        let configuration = inMemory
            ? ModelConfiguration(isStoredInMemoryOnly: true)
            : ModelConfiguration(url: URL.applicationSupportDirectory.appending(path: "favorites.store"))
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
        } else if let existing = stored(headword) {
            // A tombstone: bring it back as a fresh add.
            existing.addedAt = .now
            existing.removedAt = nil
            persistLocalChange()
        } else {
            context.insert(FavoriteWord(headword: headword))
            persistLocalChange()
        }
    }

    func remove(_ headword: String) {
        guard let existing = stored(headword), existing.removedAt == nil else { return }
        existing.removedAt = .now
        persistLocalChange()
    }

    func remove(at offsets: IndexSet) {
        let now = Date.now
        for index in offsets where favorites.indices.contains(index) {
            favorites[index].removedAt = now
        }
        persistLocalChange()
    }

    // MARK: Sync

    /// Every stored record, tombstones included.
    var syncRecords: [SyncRecord] {
        allStored().map(\.syncRecord)
    }

    /// Merges the other device's records into this store and returns the
    /// merged set. Does not call `onLocalChange`.
    @discardableResult
    func merge(remote: [SyncRecord], now: Date = .now) -> [SyncRecord] {
        let stored = allStored()
        let merged = SyncMerge.merge(stored.map(\.syncRecord), remote, now: now)
        var byWord = Dictionary(stored.map { ($0.headword, $0) }, uniquingKeysWith: { first, _ in first })
        for record in merged {
            if let existing = byWord.removeValue(forKey: record.word) {
                if existing.syncRecord != record { existing.apply(record) }
            } else {
                let favorite = FavoriteWord(headword: record.word)
                favorite.apply(record)
                context.insert(favorite)
            }
        }
        // Whatever the merge dropped (expired tombstones).
        for leftover in byWord.values {
            context.delete(leftover)
        }
        try? context.save()
        reload()
        return merged
    }

    // MARK: Private

    private func stored(_ headword: String) -> FavoriteWord? {
        let descriptor = FetchDescriptor<FavoriteWord>(
            predicate: #Predicate { $0.headword == headword }
        )
        return try? context.fetch(descriptor).first
    }

    private func allStored() -> [FavoriteWord] {
        (try? context.fetch(FetchDescriptor<FavoriteWord>())) ?? []
    }

    private func persistLocalChange() {
        try? context.save()
        reload()
        onLocalChange?()
    }

    private func reload() {
        let descriptor = FetchDescriptor<FavoriteWord>(
            predicate: #Predicate { $0.removedAt == nil },
            sortBy: [SortDescriptor(\.addedAt, order: .reverse)]
        )
        favorites = (try? context.fetch(descriptor)) ?? []
        headwords = Set(favorites.map(\.headword))
    }
}
