import Foundation
import GRDB

// MARK: - Table records

/// Headword row (`madde`).
struct Entry: Codable, Hashable, Sendable, FetchableRecord, TableRecord {
    static let databaseTableName = "madde"

    var id: Int64
    var word: String
    var flattenedWord: String
    /// `kac`: 0 when the word has a single entry, 1… when it is one of several homographs.
    var homographIndex: Int
    var prefix: String?
    var suffix: String?
    /// `lisan` stores `""` (never NULL) for native Turkish words. See `displayLanguage`.
    var language: String?
    var pronunciation: String?
    var compounds: String?
    var isPlural: Bool
    var isProperNoun: Bool

    enum CodingKeys: String, CodingKey {
        case id = "madde_id"
        case word = "madde"
        case flattenedWord = "madde_duz"
        case homographIndex = "kac"
        case prefix = "on_taki"
        case suffix = "taki"
        case language = "lisan"
        case pronunciation = "telaffuz"
        case compounds = "birlesikler"
        case isPlural = "cogul_mu"
        case isProperNoun = "ozel_mi"
    }

    /// Origin language, normalized: empty string (native word) becomes nil.
    var displayLanguage: String? {
        language.flatMap { $0.isEmpty ? nil : $0 }
    }

    static let meanings = hasMany(
        Meaning.self,
        key: "meanings",
        using: ForeignKey(["madde_id"], to: ["madde_id"])
    )

    // Proverbs hang off the `madde_atasozu` pivot. The old app fetched them with
    // `atasozu WHERE madde_id IN (…)`, which returns rows in `atasozu.madde_id`
    // ascending order — NOT pivot insertion order (the two differ for 8,721
    // entries). Ordering the through-association by the proverb id reproduces the
    // old app's display order; see `DictionaryRepository.detailRequest`.
    static let proverbPivot = hasMany(
        Table("madde_atasozu"),
        using: ForeignKey(["madde_id"], to: ["madde_id"])
    )

    static let proverbs = hasMany(
        Proverb.self,
        through: proverbPivot,
        using: Table("madde_atasozu").belongsTo(
            Proverb.self,
            using: ForeignKey(["atasozu_madde_id"], to: ["madde_id"])
        ),
        key: "proverbs"
    )
}

/// Meaning row (`anlam`).
struct Meaning: Codable, Hashable, Sendable, FetchableRecord, TableRecord {
    static let databaseTableName = "anlam"

    var id: Int64
    var entryID: Int64
    var order: Int
    var text: String

    enum CodingKeys: String, CodingKey {
        case id = "anlam_id"
        case entryID = "madde_id"
        case order = "anlam_sira"
        case text = "anlam"
    }

    static let examples = hasMany(
        Example.self,
        key: "examples",
        using: ForeignKey(["anlam_id"], to: ["anlam_id"])
    )

    // Property order: `anlam_ozellik` rowid order always agrees with ozellik_id
    // order in the shipped data (verified: zero inversions), so ordering the
    // destination by ozellik_id reproduces the old app's display order.
    static let properties = hasMany(
        Property.self,
        through: hasMany(
            Table("anlam_ozellik"),
            using: ForeignKey(["anlam_id"], to: ["anlam_id"])
        ),
        using: Table("anlam_ozellik").belongsTo(
            Property.self,
            using: ForeignKey(["ozellik_id"], to: ["ozellik_id"])
        ),
        key: "properties"
    )
}

/// Usage example row (`ornek`).
struct Example: Codable, Hashable, Sendable, FetchableRecord, TableRecord {
    static let databaseTableName = "ornek"

    var id: Int64
    var meaningID: Int64
    var order: Int
    /// A handful of rows are NULL or empty in the shipped data.
    var text: String?
    var authorID: Int64?

    enum CodingKeys: String, CodingKey {
        case id = "ornek_id"
        case meaningID = "anlam_id"
        case order = "ornek_sira"
        case text = "ornek"
        case authorID = "yazar_id"
    }

    static let author = belongsTo(
        Author.self,
        key: "author",
        using: ForeignKey(["yazar_id"], to: ["yazar_id"])
    )
}

/// Author row (`yazar`).
struct Author: Codable, Hashable, Sendable, FetchableRecord, TableRecord {
    static let databaseTableName = "yazar"

    var id: Int64
    var fullName: String
    var shortName: String

    enum CodingKeys: String, CodingKey {
        case id = "yazar_id"
        case fullName = "tam_adi"
        case shortName = "kisa_adi"
    }
}

/// Grammatical property row (`ozellik`), e.g. "isim" / "a.".
struct Property: Codable, Hashable, Sendable, FetchableRecord, TableRecord {
    static let databaseTableName = "ozellik"

    var id: Int64
    var fullName: String
    var shortName: String

    enum CodingKeys: String, CodingKey {
        case id = "ozellik_id"
        case fullName = "tam_adi"
        case shortName = "kisa_adi"
    }
}

/// Proverb row (`atasozu`). Every proverb is itself a `madde` row
/// (`atasozu.madde_id` references `madde.madde_id`, text is identical),
/// so proverb detail is an ordinary entry lookup by this id.
struct Proverb: Codable, Hashable, Sendable, FetchableRecord, TableRecord {
    static let databaseTableName = "atasozu"

    var id: Int64
    var text: String

    enum CodingKeys: String, CodingKey {
        case id = "madde_id"
        case text = "madde"
    }
}

// MARK: - Aggregates

// Property names must match the association keys declared above
// ("meanings", "examples", "author", "properties", "proverbs");
// the one non-matching property per level decodes the base row.

/// An example together with its optional author.
struct ExampleDetail: Decodable, Hashable, Sendable, FetchableRecord {
    var example: Example
    var author: Author?
}

/// A meaning together with its ordered examples and properties.
struct MeaningDetail: Decodable, Hashable, Sendable, FetchableRecord {
    var meaning: Meaning
    var examples: [ExampleDetail]
    var properties: [Property]
}

/// A fully populated dictionary entry: the object graph the UI renders.
struct EntryDetail: Decodable, Hashable, Sendable, FetchableRecord {
    var entry: Entry
    var meanings: [MeaningDetail]
    var proverbs: [Proverb]
}

/// The word-of-the-day: a headword plus a teaser from its first meaning —
/// the meaning text, its first grammatical property, and its first example.
struct DailyWord: Hashable, Sendable {
    var id: Int64
    var word: String
    var meaning: String?
    /// Full name of the first meaning's first property, e.g. "isim".
    var property: String?
    var example: String?
    var exampleAuthor: String?
    /// The second meaning, if any. The medium widget shows it in place of
    /// the example when the first meaning has none.
    var secondMeaning: String?

    /// Blank stand-in for a redacted loading placeholder.
    static let placeholder = DailyWord(
        id: 0,
        word: "kelime",
        meaning: "Bir anlamı olan, tek başına kullanılabilen ses veya ses birliği.",
        property: "isim"
    )

    /// Real dictionary content for widget galleries, placeholders and previews.
    static let sample = DailyWord(
        id: 0,
        word: "gönül",
        meaning: "Sevgi, istek, düşünüş, anma, hatır vb. kalpte oluşan duyguların kaynağı",
        property: "isim",
        example: "Gönüllerin birbirine kaynaştığı o günler millî bayramlarımızdan biriydi.",
        exampleAuthor: "Orhan Seyfi Orhon"
    )
}
