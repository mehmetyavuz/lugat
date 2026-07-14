import Foundation
import GRDB

/// Async, read-only access to the bundled dictionary.
///
/// Every lookup returns a fully populated graph in a constant number of
/// batched queries (GRDB prefetches association rows with `WHERE … IN`),
/// replacing the old app's per-row query cascades.
struct DictionaryRepository: Sendable {
    private let database: DatabaseQueue

    init(database: DatabaseQueue) {
        self.database = database
    }

    /// A repository over the dictionary shipped in the app bundle.
    static func bundled() throws -> DictionaryRepository {
        DictionaryRepository(database: try DictionaryDatabase.openBundled())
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

    /// Detail for a proverb identified by its exact text.
    func proverbEntry(matching text: String) async throws -> EntryDetail? {
        try await entries(matching: text).first
    }

    /// Total number of headwords; cheap sanity/smoke check.
    func entryCount() async throws -> Int {
        try await database.read { db in
            try Entry.fetchCount(db)
        }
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
