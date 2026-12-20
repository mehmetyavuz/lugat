import Foundation

/// A headword found from a description, with the definition that matched.
struct DefinitionHit: Sendable, Hashable, Identifiable {
    /// A run of the definition's text; `isMatch` marks a word the description shares.
    struct Segment: Sendable, Hashable {
        let text: String
        let isMatch: Bool
    }

    let headword: String
    let entryId: Int64
    /// The sense number ("anlam_sira") of the matching definition.
    let senseNumber: Int
    let definition: String
    let segments: [Segment]
    /// How many of the description's content words the definition contains.
    let matchedTerms: Int
    /// How many content words the description had.
    let termCount: Int
    /// Rarer shared words weigh more (inverse document frequency).
    let score: Double

    var id: Int64 { entryId }
}

/// "Anlamdan kelime bulma": finds headwords whose definition says what the
/// user describes — "kalpte oluşan duyguların kaynağı" → gönül. Offline: the
/// description's words are reduced to roots like the indexed definitions
/// (`DefinitionTerms`), then definitions are ranked by how many of those
/// roots they contain, rarer roots weighing more.
struct ReverseDictionary: Sendable {
    let index: DefinitionIndex
    let repository: DictionaryRepository
    let terms: DefinitionTerms

    /// At most this many content words of a description are searched.
    static let maxTerms = 8

    /// The best headwords for `description`, one per entry, best first.
    func search(_ description: String, limit: Int = 20) async throws -> [DefinitionHit] {
        var queryTerms: [String] = []
        for term in terms.terms(in: description) where !queryTerms.contains(term) {
            queryTerms.append(term)
        }
        queryTerms = Array(queryTerms.prefix(Self.maxTerms))
        guard !queryTerms.isEmpty else { return [] }

        let total = Double(max(try await repository.definitionCount(), 1))
        var score: [Int64: Double] = [:]
        var matched: [Int64: Set<String>] = [:]
        for term in queryTerms {
            let ids = try await index.definitions(containing: term)
            guard !ids.isEmpty else { continue }
            let idf = log(1 + total / Double(ids.count))
            for id in ids {
                score[id, default: 0] += idf
                matched[id, default: []].insert(term)
            }
        }

        // Rank definitions before reading them: most shared words, then weight.
        let candidates = score.keys
            .sorted { (matched[$0]!.count, score[$0]!) > (matched[$1]!.count, score[$1]!) }
            .prefix(300)
        let rows = try await repository.definitions(ids: Array(candidates))

        var best: [Int64: DefinitionHit] = [:]
        for row in rows {
            let shared = matched[row.anlamId] ?? []
            let hit = DefinitionHit(
                headword: row.madde,
                entryId: row.maddeId,
                senseNumber: row.anlamSira,
                definition: row.anlam,
                segments: segments(of: row.anlam, matching: shared),
                matchedTerms: shared.count,
                termCount: queryTerms.count,
                score: score[row.anlamId] ?? 0
            )
            if let current = best[row.maddeId], !Self.ranks(hit, before: current) { continue }
            best[row.maddeId] = hit
        }
        return best.values.sorted(by: Self.ranks).prefix(limit).map { $0 }
    }

    /// More shared words, then rarer ones, then the earlier sense, then the headword.
    static func ranks(_ a: DefinitionHit, before b: DefinitionHit) -> Bool {
        if a.matchedTerms != b.matchedTerms { return a.matchedTerms > b.matchedTerms }
        if abs(a.score - b.score) > 0.0001 { return a.score > b.score }
        if a.senseNumber != b.senseNumber { return a.senseNumber < b.senseNumber }
        return a.headword < b.headword
    }

    /// The definition split into words and the text between them, each word
    /// marked when its root is one of `shared`.
    private func segments(of definition: String, matching shared: Set<String>) -> [DefinitionHit.Segment] {
        var segments: [DefinitionHit.Segment] = []
        var current = ""
        var inWord = false
        func flush() {
            guard !current.isEmpty else { return }
            let isMatch = inWord && terms.terms(in: current).contains { shared.contains($0) }
            if let last = segments.last, last.isMatch == isMatch, !isMatch {
                segments[segments.count - 1] = .init(text: last.text + current, isMatch: false)
            } else {
                segments.append(.init(text: current, isMatch: isMatch))
            }
            current = ""
        }
        for character in definition {
            if character.isLetter != inWord {
                flush()
                inWord = character.isLetter
            }
            current.append(character)
        }
        flush()
        return segments
    }
}
