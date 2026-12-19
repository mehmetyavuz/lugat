import Foundation
import Observation

/// App-wide state on the watch: the dictionary, today's word, and the
/// autocomplete index (loaded only when search is first opened, since
/// folding ~92k words takes a moment on the watch).
@MainActor
@Observable
final class WatchModel {
    let repository: DictionaryRepository?
    private(set) var wordOfTheDay: DailyWord?
    private(set) var autocomplete: AutocompleteIndex?

    init() {
        repository = try? DictionaryRepository.bundled()
    }

    func loadWordOfTheDay() async {
        guard wordOfTheDay == nil, let repository else { return }
        wordOfTheDay = try? await repository.wordOfTheDay()
    }

    func loadAutocomplete() async {
        guard autocomplete == nil else { return }
        autocomplete = await Task.detached(priority: .userInitiated) {
            try? AutocompleteIndex.loadBundled()
        }.value
    }
}
