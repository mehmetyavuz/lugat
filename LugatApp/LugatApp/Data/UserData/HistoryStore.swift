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

    /// Recently viewed words, most recent first.
    private(set) var entries: [HistoryEntry] = []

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

    /// Records a view of `headword`: bumps its timestamp if already present,
    /// otherwise inserts it, then trims to the cap.
    func record(_ headword: String) {
        let descriptor = FetchDescriptor<HistoryEntry>(
            predicate: #Predicate { $0.headword == headword }
        )
        if let existing = try? context.fetch(descriptor).first {
            existing.viewedAt = .now
        } else {
            context.insert(HistoryEntry(headword: headword))
        }
        trim()
        persist()
    }

    func remove(at offsets: IndexSet) {
        for index in offsets where entries.indices.contains(index) {
            context.delete(entries[index])
        }
        persist()
    }

    func clear() {
        for entry in entries {
            context.delete(entry)
        }
        persist()
    }

    private func trim() {
        let descriptor = FetchDescriptor<HistoryEntry>(
            sortBy: [SortDescriptor(\.viewedAt, order: .reverse)]
        )
        guard let all = try? context.fetch(descriptor), all.count > Self.cap else { return }
        for entry in all[Self.cap...] {
            context.delete(entry)
        }
    }

    private func persist() {
        try? context.save()
        reload()
    }

    private func reload() {
        var descriptor = FetchDescriptor<HistoryEntry>(
            sortBy: [SortDescriptor(\.viewedAt, order: .reverse)]
        )
        descriptor.fetchLimit = Self.cap
        entries = (try? context.fetch(descriptor)) ?? []
    }
}
