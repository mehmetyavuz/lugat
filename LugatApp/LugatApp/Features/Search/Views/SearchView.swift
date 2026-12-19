import SwiftUI

/// The home and search screen. A running head and the search line sit on top;
/// below, the idle page (word of the day, favorites, history) or the live
/// suggestions. Owns the navigation stack, so word rows push by value without
/// iOS list chevrons.
struct SearchView: View {
    @State private var viewModel: SearchViewModel
    @State private var path = NavigationPath()
    @State private var didFocusOnLaunch = false
    @FocusState private var searchFocused: Bool
    @Environment(\.dictionaryRepository) private var repository

    init(index: AutocompleteIndex) {
        _viewModel = State(initialValue: SearchViewModel(index: index))
    }

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 0) {
                if viewModel.query.isEmpty {
                    AppTitleHeader()
                        .padding(.horizontal, DesignTokens.Spacing.page)
                        .padding(.top, DesignTokens.Spacing.sm)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
                searchLine
                    .padding(.horizontal, DesignTokens.Spacing.page)
                    .padding(.top, 14)
                content
            }
            .animation(.easeInOut(duration: 0.2), value: viewModel.query.isEmpty)
            .screenCanvas()
            .navigationTitle("Lügat")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { word in
                EntryDetailView(headword: word)
            }
            .navigationDestination(for: Proverb.self) { proverb in
                ProverbDetailView(proverb: proverb)
            }
            .task {
                // Focus the search line once at launch. Setting focus in the
                // first frame is dropped while the stack is still appearing,
                // so wait a beat.
                guard !didFocusOnLaunch else { return }
                didFocusOnLaunch = true
                try? await Task.sleep(for: .milliseconds(350))
                // Opened from a widget straight into a word: leave the keyboard down.
                if path.isEmpty { searchFocused = true }
            }
            .task { await viewModel.loadIdleContent(using: repository) }
        }
        .tint(.ink)
        .onOpenURL { url in
            guard let word = DeepLink.headword(from: url) else { return }
            searchFocused = false
            path = NavigationPath([word])
        }
    }

    private var searchLine: some View {
        HStack(spacing: 14) {
            SearchField(text: $viewModel.query, focus: $searchFocused)
            if searchFocused || !viewModel.query.isEmpty {
                Button("Vazgeç") {
                    viewModel.query = ""
                    searchFocused = false
                }
                .font(.lugat(.textItalic, 16, relativeTo: .callout))
                .foregroundStyle(Color.cherry)
                .buttonStyle(.plain)
                .frame(minHeight: DesignTokens.minTapHeight)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.query.isEmpty {
            IdleHomeList(
                wordOfTheDay: viewModel.wordOfTheDay,
                entryCount: viewModel.entryCount,
                open: open
            )
        } else if viewModel.hasNoMatches {
            NoResultsView(query: viewModel.trimmedQuery)
        } else {
            SuggestionsList(
                suggestions: viewModel.suggestions,
                query: viewModel.resultsQuery,
                open: open
            )
        }
    }

    private func open(_ word: String) {
        searchFocused = false
        path.append(word)
    }
}
