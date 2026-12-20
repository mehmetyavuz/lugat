import Foundation
import GRDB

/// The bundled full-text index of every definition (`definitions.sqlite3`,
/// built by `Tools/build-definitions-index.sh`): rows are `anlam_id`s, terms
/// are the definition's words reduced to headword roots (`DefinitionTerms`).
/// It stores no text; meanings are read from the dictionary itself.
struct DefinitionIndex: Sendable {
    private let database: DictionaryConnection

    init(database: DictionaryConnection) {
        self.database = database
    }

    static func bundled() throws -> DefinitionIndex {
        DefinitionIndex(database: try DictionaryConnection { try DictionaryDatabase.openBundled(resource: "definitions") })
    }

    /// The `anlam_id`s of every definition containing `term` (one root, as
    /// `DefinitionTerms` writes it).
    func definitions(containing term: String) async throws -> [Int64] {
        // Quoted so FTS5 reads the term literally, never as query syntax.
        let phrase = "\"" + term.replacingOccurrences(of: "\"", with: "") + "\""
        return try await database.read { db in
            try Int64.fetchAll(db, sql: "SELECT rowid FROM definitions WHERE definitions MATCH ?", arguments: [phrase])
        }
    }
}
