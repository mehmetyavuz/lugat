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
    /// The trimmed query that `suggestions` answer. While it differs from the
    /// current query a search is still in flight.
    private(set) var resultsQuery = ""
    private(set) var wordOfTheDay: DailyWord?
    /// Headword count, shown in the idle screen's colophon.
    private(set) var entryCount: Int?

    private let index: AutocompleteIndex
    private let debounce: Duration
    private var searchTask: Task<Void, Never>?

    init(index: AutocompleteIndex, debounce: Duration = .milliseconds(200)) {
        self.index = index
        self.debounce = debounce
    }

    var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// True only once the search for the current query has finished and found
    /// nothing — never while results are still on their way.
    var hasNoMatches: Bool {
        !trimmedQuery.isEmpty && resultsQuery == trimmedQuery && suggestions.isEmpty
    }

    /// The headword that `text` names exactly (Turkish-folded), if any:
    /// voice search opens it directly instead of listing suggestions.
    func exactHeadword(for text: String) async -> String? {
        let index = index
        return await Task.detached { index.headword(matching: text) }.value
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
            resultsQuery = ""
            return
        }

        let index = index
        let debounce = debounce
        searchTask = Task { [weak self] in
            try? await Task.sleep(for: debounce)
            guard !Task.isCancelled else { return }
            let hits = await Task.detached { index.suggestions(for: text) }.value
            guard !Task.isCancelled else { return }
            self?.suggestions = hits
            self?.resultsQuery = text
        }
    }
}
