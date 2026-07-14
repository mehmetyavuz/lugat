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
    private(set) var wordOfTheDay: DailyWord?

    private let index: AutocompleteIndex
    private let debounce: Duration
    private var searchTask: Task<Void, Never>?

    init(index: AutocompleteIndex, debounce: Duration = .milliseconds(200)) {
        self.index = index
        self.debounce = debounce
    }

    /// True once the user has typed something but no words match.
    var hasNoMatches: Bool {
        !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && suggestions.isEmpty
    }

    /// Loads the word of the day once (kept for the session).
    func loadWordOfTheDay(using repository: DictionaryRepository?) async {
        guard wordOfTheDay == nil, let repository else { return }
        wordOfTheDay = try? await repository.wordOfTheDay()
    }

    private func queryChanged() {
        searchTask?.cancel()

        let text = query
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            suggestions = []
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
        }
    }
}
