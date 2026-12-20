import Foundation

/// In-memory prefix index over the bundled `autocomplete.json` (~92k headwords).
///
/// Each word is stored once with its precomputed Turkish fold key, so a lookup
/// is a single linear prefix scan with no per-keystroke re-folding. The word
/// list ships alphabetically ordered, so results come out alphabetically and an
/// exact-prefix match (e.g. "kitap" for query "kitap") surfaces near the top.
struct AutocompleteIndex: Sendable {
    private struct Term: Sendable {
        let folded: String
        let display: String
    }

    private let terms: [Term]
    /// Fold key → headwords with that key, in source order, for exact lookups.
    private let byFold: [String: [String]]

    /// Number of indexed words; primarily for tests/diagnostics.
    var count: Int { terms.count }

    private init(terms: [Term]) {
        self.terms = terms
        var byFold: [String: [String]] = [:]
        byFold.reserveCapacity(terms.count)
        for term in terms { byFold[term.folded, default: []].append(term.display) }
        self.byFold = byFold
    }

    /// An index over the given words, in the given order (tests and previews).
    init(words: [String]) {
        self.init(terms: words.map { Term(folded: TurkishText.fold($0), display: $0) })
    }

    /// Loads and folds `autocomplete.json` from the bundle. Call off the main
    /// actor — decoding + folding ~92k strings takes a beat.
    static func loadBundled(from bundle: Bundle = .main) throws -> AutocompleteIndex {
        guard let url = bundle.url(forResource: "autocomplete", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let words = try JSONDecoder().decode([String].self, from: try Data(contentsOf: url))
        return AutocompleteIndex(words: words)
    }

    /// The headword that is exactly `text` once both are folded (so "Kitap"
    /// finds "kitap" and "aciz" finds "âciz"), or nil. A word spelled exactly
    /// as given wins over one that only folds to it ("hala" over "hâlâ").
    func headword(matching text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = TurkishText.fold(trimmed)
        guard !key.isEmpty, let words = byFold[key] else { return nil }
        return words.first { $0 == trimmed } ?? words.first
    }

    /// Up to `limit` distinct headwords whose fold key is prefixed by the
    /// folded `query`, in the source (alphabetical) order. Empty query → no
    /// results. Duplicates in the source list are collapsed.
    func suggestions(for query: String, limit: Int = 10) -> [String] {
        let key = TurkishText.fold(query.trimmingCharacters(in: .whitespacesAndNewlines))
        guard !key.isEmpty else { return [] }

        var results: [String] = []
        var seen = Set<String>()
        for term in terms where term.folded.hasPrefix(key) {
            guard seen.insert(term.display).inserted else { continue }
            results.append(term.display)
            if results.count == limit { break }
        }
        return results
    }
}
