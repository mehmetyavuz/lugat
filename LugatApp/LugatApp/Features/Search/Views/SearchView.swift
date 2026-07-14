import SwiftUI

/// The search screen: a focused search field with live prefix autocomplete.
/// While idle it shows the word of the day; selecting any result pushes detail.
struct SearchView: View {
    @State private var viewModel: SearchViewModel
    @FocusState private var searchFocused: Bool
    @Environment(\.dictionaryRepository) private var repository

    init(index: AutocompleteIndex) {
        _viewModel = State(initialValue: SearchViewModel(index: index))
    }

    var body: some View {
        content
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle("Lügat")
            .navigationDestination(for: String.self) { word in
                EntryDetailView(headword: word)
            }
            .navigationDestination(for: Proverb.self) { proverb in
                ProverbDetailView(proverb: proverb)
            }
            .searchable(
                text: $viewModel.query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Kelime ara…"
            )
            .searchFocused($searchFocused)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .onAppear { searchFocused = true }
            .task { await viewModel.loadWordOfTheDay(using: repository) }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.query.isEmpty {
            idleContent
        } else if viewModel.hasNoMatches {
            ContentUnavailableView.search(text: viewModel.query)
                .screenCanvas()
        } else {
            resultsList
        }
    }

    private var resultsList: some View {
        List(viewModel.suggestions, id: \.self) { word in
            NavigationLink(value: word) {
                Text(word)
                    .font(.body)
            }
            .listRowBackground(Color.cardBackground)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .screenCanvas()
    }

    private var idleContent: some View {
        ScrollView {
            VStack(spacing: DesignTokens.Spacing.lg) {
                if let wordOfTheDay = viewModel.wordOfTheDay {
                    NavigationLink(value: wordOfTheDay.word) {
                        WordOfTheDayCard(word: wordOfTheDay)
                    }
                    .buttonStyle(.plain)
                } else {
                    WordOfTheDayCard(word: .placeholder)
                        .redacted(reason: .placeholder)
                }
            }
            .padding(DesignTokens.Spacing.lg)
        }
        .screenCanvas()
    }
}
