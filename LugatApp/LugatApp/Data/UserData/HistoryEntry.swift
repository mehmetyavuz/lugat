import Foundation
import SwiftData

/// A recently viewed headword. Keyed by the word (unique) — revisiting a word
/// bumps `viewedAt` instead of inserting a duplicate.
@Model
final class HistoryEntry {
    @Attribute(.unique) var headword: String
    var viewedAt: Date

    init(headword: String, viewedAt: Date = .now) {
        self.headword = headword
        self.viewedAt = viewedAt
    }
}
