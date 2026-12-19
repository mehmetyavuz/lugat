import Foundation
import SwiftData

/// A recently viewed headword. Keyed by the word (unique) — revisiting a word
/// bumps `viewedAt` instead of inserting a duplicate.
///
/// A removed entry is kept as a tombstone (`removedAt` set) so the removal can
/// sync to the other device; `HistoryStore` hides tombstones.
@Model
final class HistoryEntry {
    @Attribute(.unique) var headword: String
    var viewedAt: Date
    var removedAt: Date?

    init(headword: String, viewedAt: Date = .now, removedAt: Date? = nil) {
        self.headword = headword
        self.viewedAt = viewedAt
        self.removedAt = removedAt
    }

    var syncRecord: SyncRecord {
        SyncRecord(word: headword, date: removedAt ?? viewedAt, removed: removedAt != nil)
    }

    func apply(_ record: SyncRecord) {
        if record.removed {
            removedAt = record.date
        } else {
            viewedAt = record.date
            removedAt = nil
        }
    }
}
