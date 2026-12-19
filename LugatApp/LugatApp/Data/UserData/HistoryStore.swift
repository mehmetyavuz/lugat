import Foundation
import Observation
import SwiftData

/// The single owner of view-history persistence. Views observe this and call
/// its methods; they never touch `ModelContext` directly.
@MainActor
@Observable
final class HistoryStore {
    /// The most recent cap of viewed headwords is kept.
    static let cap = 50

    /// Recently viewed words, most recent first. Tombstones are not included.
    private(set) var entries: [HistoryEntry] = []

    /// Called after every local change (not after a merge), so the sync
    /// service can send the new state to the other device.
    @ObservationIgnored var onLocalChange: (() -> Void)?

    private let container: ModelContainer

    init(inMemory: Bool = false) {
        // A distinct store file per model: two containers sharing the default
        // `default.store` would each define only their own table, so the other's
        // saves fail with "no such table".
        let configuration = inMemory
            ? ModelConfiguration(isStoredInMemoryOnly: true)
            : ModelConfiguration(url: URL.applicationSupportDirectory.appending(path: "history.store"))
        if let container = try? ModelContainer(for: HistoryEntry.self, configurations: configuration) {
            self.container = container
        } else {
            self.container = try! ModelContainer(
                for: HistoryEntry.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true)
            )
        }
        reload()
    }

    private var context: ModelContext { container.mainContext }

    /// Records a view of `headword`: bumps its timestamp if already present
    /// (or revives its tombstone), otherwise inserts it, then trims to the cap.
    func record(_ headword: String) {
        let descriptor = FetchDescriptor<HistoryEntry>(
            predicate: #Predicate { $0.headword == headword }
        )
        if let existing = try? context.fetch(descriptor).first {
            existing.viewedAt = .now
            existing.removedAt = nil
        } else {
            context.insert(HistoryEntry(headword: headword))
        }
        trim()
        persistLocalChange()
    }

    func remove(at offsets: IndexSet) {
        let now = Date.now
        for index in offsets where entries.indices.contains(index) {
            entries[index].removedAt = now
        }
        persistLocalChange()
    }

    func clear() {
        let now = Date.now
        for entry in entries {
            entry.removedAt = now
        }
        persistLocalChange()
    }

    // MARK: Sync

    /// Every stored record, tombstones included.
    var syncRecords: [SyncRecord] {
        allStored().map(\.syncRecord)
    }

    /// Merges the other device's records into this store (keeping the newest
    /// `cap` live entries) and returns the merged set. Does not call
    /// `onLocalChange`.
    @discardableResult
    func merge(remote: [SyncRecord], now: Date = .now) -> [SyncRecord] {
        let stored = allStored()
        let merged = SyncMerge.merge(stored.map(\.syncRecord), remote, liveCap: Self.cap, now: now)
        var byWord = Dictionary(stored.map { ($0.headword, $0) }, uniquingKeysWith: { first, _ in first })
        for record in merged {
            if let existing = byWord.removeValue(forKey: record.word) {
                if existing.syncRecord != record { existing.apply(record) }
            } else {
                let entry = HistoryEntry(headword: record.word)
                entry.apply(record)
                context.insert(entry)
            }
        }
        // Whatever the merge dropped (over the cap, expired tombstones).
        for leftover in byWord.values {
            context.delete(leftover)
        }
        try? context.save()
        reload()
        return merged
    }

    // MARK: Private

    private func allStored() -> [HistoryEntry] {
        (try? context.fetch(FetchDescriptor<HistoryEntry>())) ?? []
    }

    /// Drops live entries over the cap. No tombstone: the other device drops
    /// them too when it merges, since the merge keeps the same newest `cap`.
    private func trim() {
        let descriptor = FetchDescriptor<HistoryEntry>(
            predicate: #Predicate { $0.removedAt == nil },
            sortBy: [SortDescriptor(\.viewedAt, order: .reverse)]
        )
        guard let live = try? context.fetch(descriptor), live.count > Self.cap else { return }
        for entry in live[Self.cap...] {
            context.delete(entry)
        }
    }

    private func persistLocalChange() {
        try? context.save()
        reload()
        onLocalChange?()
    }

    private func reload() {
        var descriptor = FetchDescriptor<HistoryEntry>(
            predicate: #Predicate { $0.removedAt == nil },
            sortBy: [SortDescriptor(\.viewedAt, order: .reverse)]
        )
        descriptor.fetchLimit = Self.cap
        entries = (try? context.fetch(descriptor)) ?? []
    }
}
