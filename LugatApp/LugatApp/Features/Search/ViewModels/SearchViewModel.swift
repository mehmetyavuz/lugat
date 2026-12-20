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
    /// The trimmed query that `suggestions` answer. While it differs from the
    /// current query a search is still in flight.
    private(set) var resultsQuery = ""
    private(set) var wordOfTheDay: DailyWord?
    /// Headword count, shown in the idle screen's colophon.
    private(set) var entryCount: Int?

    private let index: AutocompleteIndex
    private let rootFinder: RootFinder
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
    }

    /// True once the search found no headword starting with the query but did
    /// find its dictionary form ("kitaplarımızdan" → "kitap").
    var hasOnlyRoots: Bool {
        !trimmedQuery.isEmpty && resultsQuery == trimmedQuery && suggestions.isEmpty && !roots.isEmpty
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

    /// Loads the idle screen's word of the day and entry count once.
    func loadIdleContent(using repository: DictionaryRepository?) async {
        guard let repository else { return }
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
            resultsQuery = ""
            return
        }

        let index = index
        let finder = rootFinder
        let debounce = debounce
        searchTask = Task { [weak self] in
            try? await Task.sleep(for: debounce)
            guard !Task.isCancelled else { return }
            let (hits, roots) = await Task.detached {
                let hits = index.suggestions(for: text)
                return (hits, finder.roots(of: text).filter { !hits.contains($0) })
            }.value
            guard !Task.isCancelled else { return }
            self?.suggestions = hits
            self?.roots = roots
            self?.resultsQuery = text
        }
    }
}
