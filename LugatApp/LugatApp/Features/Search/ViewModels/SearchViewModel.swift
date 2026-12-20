import Foundation
import Observation

/// Drives live prefix autocomplete for the search screen.
///
/// Each keystroke cancels the previous search, waits out a short debounce, then
/// runs the prefix scan off the main actor. Results and query live on the main
/// actor for SwiftUI to observe.
@MainActor
@Observable
final class SearchViewModel {
    var query = "" {
        didSet { queryChanged() }
    }

    private(set) var suggestions: [String] = []
    /// Headwords the query is an inflection of ("kitaplar" → "kitap"), minus
    /// any already among the suggestions.
    private(set) var roots: [String] = []
    /// Headwords whose definition matches the query read as a description
    /// ("kalpte oluşan duyguların kaynağı" → gönül); only for 2+ content words.
    private(set) var reverseHits: [DefinitionHit] = []
    /// True when no definition fits the description well and `reverseHits`
    /// holds only the closest ones.
    private(set) var reverseIsWeak = false
    /// True when the answered query had 2+ content words (a description).
    private(set) var resultsAreDescription = false
    /// The trimmed query that `suggestions` answer. While it differs from the
    /// current query a search is still in flight.
    private(set) var resultsQuery = ""
    private(set) var wordOfTheDay: DailyWord?
    /// Headword count, shown in the idle screen's colophon.
    private(set) var entryCount: Int?

    private let index: AutocompleteIndex
    private let rootFinder: RootFinder
    private var reverseDictionary: ReverseDictionary?
    private let debounce: Duration
    private var searchTask: Task<Void, Never>?

    init(index: AutocompleteIndex, debounce: Duration = .milliseconds(200)) {
        self.index = index
        self.rootFinder = RootFinder(index: index)
        self.debounce = debounce
    }

    var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// True only once the search for the current query has finished and found
    /// nothing, not even a root — never while results are still on their way.
    var hasNoMatches: Bool {
        !trimmedQuery.isEmpty && resultsQuery == trimmedQuery && suggestions.isEmpty && roots.isEmpty
            && reverseHits.isEmpty
    }

    /// True once the search found no headword starting with the query but did
    /// find its dictionary form ("kitaplarımızdan" → "kitap").
    var hasOnlyRoots: Bool {
        !trimmedQuery.isEmpty && resultsQuery == trimmedQuery && suggestions.isEmpty && !roots.isEmpty
            && reverseHits.isEmpty
    }

    /// The entry voice search opens for spoken `text`: the headword it names
    /// exactly, else the one it is an inflection of ("kitaplar" → "kitap").
    /// Nil leaves the text in the field with its suggestions.
    func spokenHeadword(for text: String) async -> String? {
        let finder = rootFinder
        return await Task.detached {
            finder.index.headword(matching: text) ?? finder.roots(of: text).first
        }.value
    }

    /// Loads the idle screen's word of the day and entry count once, and
    /// opens the reverse dictionary.
    func loadIdleContent(using repository: DictionaryRepository?) async {
        guard let repository else { return }
        if reverseDictionary == nil, let index = try? DefinitionIndex.bundled() {
            reverseDictionary = ReverseDictionary(
                index: index, repository: repository, terms: DefinitionTerms(finder: rootFinder)
            )
        }
        if wordOfTheDay == nil {
            wordOfTheDay = try? await repository.wordOfTheDay()
        }
        if entryCount == nil {
            entryCount = try? await repository.entryCount()
        }
    }

    private func queryChanged() {
        searchTask?.cancel()

        let text = trimmedQuery
        guard !text.isEmpty else {
            suggestions = []
            roots = []
            reverseHits = []
            reverseIsWeak = false
            resultsAreDescription = false
            resultsQuery = ""
            return
        }

        let index = index
        let finder = rootFinder
        let reverse = reverseDictionary
        let debounce = debounce
        searchTask = Task { [weak self] in
            try? await Task.sleep(for: debounce)
            guard !Task.isCancelled else { return }
            let (hits, roots, termCount) = await Task.detached {
                let hits = index.suggestions(for: text)
                let roots = finder.roots(of: text).filter { !hits.contains($0) }
                return (hits, roots, DefinitionTerms(finder: finder).terms(in: text).count)
            }.value
            guard !Task.isCancelled else { return }

            var reverseHits: [DefinitionHit] = []
            var reverseIsWeak = false
            if termCount >= 2, let reverse {
                let found = ((try? await reverse.search(text)) ?? []).filter { !hits.contains($0.headword) }
                guard !Task.isCancelled else { return }
                (reverseHits, reverseIsWeak) = Self.shown(found, besideSuggestions: !hits.isEmpty)
            }

            // Everything lands at once, so "no results" never flashes while
            // the definitions are still being searched.
            guard let self else { return }
            self.suggestions = hits
            self.roots = roots
            self.reverseHits = reverseHits
            self.reverseIsWeak = reverseIsWeak
            self.resultsAreDescription = termCount >= 2
            self.resultsQuery = text
        }
    }

    /// Strong hits share at least two words and half the description's
    /// words; up to 10 beside prefix suggestions, 20 alone. With no strong
    /// hit, the 5 closest are shown as weak ones.
    nonisolated static func shown(_ found: [DefinitionHit], besideSuggestions: Bool) -> ([DefinitionHit], Bool) {
        let strong = found.filter { $0.matchedTerms >= 2 && $0.matchedTerms * 2 >= $0.termCount }
        if !strong.isEmpty {
            return (Array(strong.prefix(besideSuggestions ? 10 : 20)), false)
        }
        return (Array(found.prefix(5)), !found.isEmpty)
    }
}
