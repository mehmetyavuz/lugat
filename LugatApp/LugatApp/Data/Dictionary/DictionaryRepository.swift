import Foundation
import GRDB

/// Async, read-only access to the bundled dictionary.
///
/// Every lookup returns a fully populated graph in a constant number of
/// batched queries (GRDB prefetches association rows with `WHERE … IN`),
/// replacing the old app's per-row query cascades.
struct DictionaryRepository: Sendable {
    private let database: DictionaryConnection

    init(database: DictionaryConnection) {
        self.database = database
    }

    /// A repository over the dictionary shipped in the app bundle.
    static func bundled() throws -> DictionaryRepository {
        DictionaryRepository(database: try DictionaryConnection { try DictionaryDatabase.openBundled() })
    }

    /// All entries whose headword is exactly `word`, in homograph order.
    /// Homographs (e.g. "Avar" I and II) are separate `madde` rows sharing
    /// one headword; callers render one section per entry.
    func entries(matching word: String) async throws -> [EntryDetail] {
        try await database.read { db in
            try Self.detailRequest(
                Entry
                    .filter(Column("madde") == word)
                    .order(Column("kac"), Column("madde_id"))
            )
            .fetchAll(db)
        }
    }

    /// The entry with the given `madde_id`, or nil.
    func entry(id: Int64) async throws -> EntryDetail? {
        try await database.read { db in
            try Self.detailRequest(Entry.filter(key: id)).fetchOne(db)
        }
    }

    /// Detail for a proverb tapped in an entry. Proverbs are themselves
    /// `madde` rows, so this is an ordinary entry lookup by the proverb's id.
    /// Note: at least one shipped proverb (madde 27115) has no meanings at
    /// all — callers must tolerate an empty `meanings` array.
    func proverbEntry(id: Int64) async throws -> EntryDetail? {
        try await entry(id: id)
    }

    /// The meanings with the given `anlam_id`s and their headwords, in no
    /// particular order (reverse dictionary results).
    func definitions(ids: [Int64]) async throws -> [DefinitionRow] {
        guard !ids.isEmpty else { return [] }
        return try await database.read { db in
            try DefinitionRow.fetchAll(db, sql: """
                SELECT anlam.anlam_id, anlam.anlam_sira, anlam.anlam, madde.madde_id, madde.madde
                FROM anlam JOIN madde ON madde.madde_id = anlam.madde_id
                WHERE anlam.anlam_id IN (\(databaseQuestionMarks(count: ids.count)))
                """, arguments: StatementArguments(ids))
        }
    }

    /// Number of meanings (definitions) in the dictionary.
    func definitionCount() async throws -> Int {
        try await database.read { db in try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM anlam") ?? 0 }
    }

    /// Total number of headwords; cheap sanity/smoke check.
    func entryCount() async throws -> Int {
        try await database.read { db in
            try Entry.fetchCount(db)
        }
    }

    /// A "word of the day" chosen deterministically from `date`: a real word
    /// (not a proverb, proper noun, or plural) with at least one meaning. The
    /// same day always yields the same word; it rotates once per local day.
    ///
    /// The day index goes through `scatteredOffset`, a permutation of the
    /// eligible words: consecutive days land on unrelated words, and no word
    /// comes back until every eligible word has been shown. It needs no stored
    /// history, so the app, its widgets, the watch and its complications all
    /// show the same word, and widget timelines can compute future days.
    func wordOfTheDay(for date: Date = Date()) async throws -> DailyWord? {
        try await database.read { db in
            let eligible = "cesit = 0 AND ozel_mi = 0 AND cogul_mu = 0 AND anlam_say > 0"
            let count = try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM madde WHERE \(eligible)") ?? 0
            guard count > 0 else { return nil }

            let offset = Self.scatteredOffset(day: Self.dayIndex(for: date), count: count)
            guard let head = try Row.fetchOne(db, sql: """
                SELECT madde_id, madde FROM madde
                WHERE \(eligible)
                ORDER BY madde_id
                LIMIT 1 OFFSET ?
                """, arguments: [offset]) else { return nil }

            // Follow-up lookups run one at a time on purpose: the shipped
            // database has no indexes, so a correlated subquery here would
            // rescan `anlam` for every skipped row.
            let id: Int64 = head["madde_id"]
            var daily = DailyWord(id: id, word: head["madde"])
            let meanings = try Row.fetchAll(db, sql: """
                SELECT anlam_id, anlam FROM anlam
                WHERE madde_id = ? ORDER BY anlam_sira LIMIT 2
                """, arguments: [id])
            guard let meaning = meanings.first else { return daily }

            let meaningID: Int64 = meaning["anlam_id"]
            daily.meaning = meaning["anlam"]
            daily.secondMeaning = meanings.dropFirst().first?["anlam"]
            daily.property = try String.fetchOne(db, sql: """
                SELECT o.tam_adi FROM anlam_ozellik ao
                JOIN ozellik o ON o.ozellik_id = ao.ozellik_id
                WHERE ao.anlam_id = ? ORDER BY o.ozellik_id LIMIT 1
                """, arguments: [meaningID])
            if let example = try Row.fetchOne(db, sql: """
                SELECT e.ornek, y.tam_adi FROM ornek e
                LEFT JOIN yazar y ON y.yazar_id = e.yazar_id
                WHERE e.anlam_id = ? AND ifnull(e.ornek, '') <> ''
                ORDER BY e.ornek_sira LIMIT 1
                """, arguments: [meaningID]) {
                daily.example = example["ornek"]
                daily.exampleAuthor = example["tam_adi"]
            }
            return daily
        }
    }

    /// Non-negative day count for `date` in the current calendar — stable
    /// within a local day, advancing by one each day.
    static func dayIndex(for date: Date, calendar: Calendar = .current) -> Int {
        let days = Int(calendar.startOfDay(for: date).timeIntervalSinceReferenceDate / 86_400)
        return max(0, days)
    }

    /// Maps `day` to an offset in `0..<count` with a bijection: a four-round
    /// Feistel network over the smallest even-bit power of two that holds
    /// `count`, cycle-walking any value that lands past the end. Any `count`
    /// consecutive days get `count` different offsets, and neighboring days
    /// land far apart.
    static func scatteredOffset(day: Int, count: Int) -> Int {
        precondition(count > 0)
        let halfBits = max(1, (Int.bitWidth - (count - 1).leadingZeroBitCount + 1) / 2)
        let mask = (1 << halfBits) - 1

        func permute(_ value: Int) -> Int {
            var left = value >> halfBits
            var right = value & mask
            for round in 0..<4 {
                // SplitMix64 finalizer as the round function.
                var x = UInt64(right) &+ UInt64(round + 1) &* 0x9E37_79B9_7F4A_7C15
                x = (x ^ (x >> 30)) &* 0xBF58_476D_1CE4_E5B9
                x = (x ^ (x >> 27)) &* 0x94D0_49BB_1331_11EB
                x ^= x >> 31
                (left, right) = (right, left ^ (Int(truncatingIfNeeded: x) & mask))
            }
            return (left << halfBits) | right
        }

        // The domain is at most 4 × count, so this walks a few steps at most.
        var offset = permute(((day % count) + count) % count)
        while offset >= count { offset = permute(offset) }
        return offset
    }

    /// The full-graph request: meanings in `anlam_sira` order (the old app
    /// relied on rowid order, which is wrong for 8 entries), examples in
    /// `ornek_sira` order with their optional author, properties in
    /// `ozellik_id` order, and proverbs in pivot order.
    private static func detailRequest(
        _ base: QueryInterfaceRequest<Entry>
    ) -> QueryInterfaceRequest<EntryDetail> {
        base
            .including(all: Entry.meanings
                .order(Column("anlam_sira"))
                .including(all: Meaning.examples
                    .order(Column("ornek_sira"))
                    .including(optional: Example.author))
                .including(all: Meaning.properties
                    .order(Column("ozellik_id"))))
            .including(all: Entry.proverbs
                .order(Column("madde_id")))
            .asRequest(of: EntryDetail.self)
    }
}
