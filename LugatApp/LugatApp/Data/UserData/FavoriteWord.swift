import Foundation
import SwiftData

/// A user's favorited headword. Keyed by the word text (unique) — the same unit
/// the app navigates by, so a favorite reopens the full entry (all homographs).
///
/// A removed favorite is kept as a tombstone (`removedAt` set) so the removal
/// can sync to the other device; `FavoritesStore` hides tombstones.
@Model
final class FavoriteWord {
    @Attribute(.unique) var headword: String
    var addedAt: Date
    var removedAt: Date?

    init(headword: String, addedAt: Date = .now, removedAt: Date? = nil) {
        self.headword = headword
        self.addedAt = addedAt
        self.removedAt = removedAt
    }

    var syncRecord: SyncRecord {
        SyncRecord(word: headword, date: removedAt ?? addedAt, removed: removedAt != nil)
    }

    func apply(_ record: SyncRecord) {
        if record.removed {
            removedAt = record.date
        } else {
            addedAt = record.date
            removedAt = nil
        }
    }
}
