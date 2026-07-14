import Foundation
import SwiftData

/// A user's favorited headword. Keyed by the word text (unique) — the same unit
/// the app navigates by, so a favorite reopens the full entry (all homographs).
@Model
final class FavoriteWord {
    @Attribute(.unique) var headword: String
    var addedAt: Date

    init(headword: String, addedAt: Date = .now) {
        self.headword = headword
        self.addedAt = addedAt
    }
}
