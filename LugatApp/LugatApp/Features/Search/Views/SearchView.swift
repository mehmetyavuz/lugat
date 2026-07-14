import SwiftUI

/// The search screen: a focused search field with live prefix autocomplete.
/// Selecting a result pushes the entry detail.
struct SearchView: View {
    @State private var viewModel: SearchViewModel
    @FocusState private var searchFocused: Bool

    init(index: AutocompleteIndex) {
        _viewModel = State(initialValue: SearchViewModel(index: index))
    }

    var body: some View {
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
        .overlay {
            if viewModel.hasNoMatches {
                ContentUnavailableView.search(text: viewModel.query)
            } else if viewModel.query.isEmpty {
                ContentUnavailableView(
                    "Kelime ara",
                    systemImage: "character.book.closed",
                    description: Text("Aramak istediğiniz kelimeyi yazın.")
                )
            }
        }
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
    }
}
