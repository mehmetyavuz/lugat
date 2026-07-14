import SwiftUI

/// Loads the dictionary's shared resources once at launch — the read-only
/// database connection and the in-memory autocomplete index — then hands them
/// to the search experience. Both are built off the main actor.
struct RootView: View {
    private struct Resources: Sendable {
        let repository: DictionaryRepository
        let autocomplete: AutocompleteIndex
    }

    private enum LoadState {
        case loading
        case ready(Resources)
        case failed(String)
    }

    @State private var state: LoadState = .loading

    var body: some View {
        switch state {
        case .loading:
            ProgressView("Sözlük yükleniyor…")
                .task { await load() }
        case .ready(let resources):
            NavigationStack {
                SearchView(index: resources.autocomplete)
            }
            .environment(\.dictionaryRepository, resources.repository)
        case .failed(let message):
            ContentUnavailableView(
                "Sözlük açılamadı",
                systemImage: "xmark.icloud",
                description: Text(message)
            )
        }
    }

    private func load() async {
        do {
            let resources = try await Task.detached(priority: .userInitiated) {
                Resources(
                    repository: try DictionaryRepository.bundled(),
                    autocomplete: try AutocompleteIndex.loadBundled()
                )
            }.value
            state = .ready(resources)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}
