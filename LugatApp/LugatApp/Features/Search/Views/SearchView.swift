import SwiftUI

/// The home and search screen. A running head and the search line sit on top;
/// below, the idle page (word of the day, favorites, history) or the live
/// suggestions. Owns the navigation stack, so word rows push by value without
/// iOS list chevrons.
struct SearchView: View {
    @State private var viewModel: SearchViewModel
    @State private var path = NavigationPath()
    @State private var didFocusOnLaunch = false
    @State private var voice = VoiceSearchModel.forApp()
    /// Bumped when voice search opens a word, for the success haptic.
    @State private var voiceOpenCount = 0
    @FocusState private var searchFocused: Bool
    @Environment(\.dictionaryRepository) private var repository

    init(index: AutocompleteIndex) {
        _viewModel = State(initialValue: SearchViewModel(index: index))
    }

    var body: some View {
        NavigationStack(path: $path) {
            page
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

    /// The page under the hidden navigation bar: running head, search line,
    /// any voice notice, then the idle list or suggestions.
    private var page: some View {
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
            if let notice = voice.notice, let line = notice.line {
                voiceLine(line, for: notice)
            }
            if let notice = voice.notice, notice.line == nil {
                VoiceNoticeView(notice: notice) { voice.dismissNotice() }
            }
            content
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.query.isEmpty)
        .modifier(VoiceFeedback(voice: voice, openCount: voiceOpenCount))
        .onChange(of: searchFocused) { _, focused in
            // Tapping into the field takes over from voice.
            guard focused else { return }
            voice.cancel()
            voice.dismissNotice()
        }
        .onChange(of: viewModel.query) {
            if !voice.isActive { voice.dismissNotice() }
        }
    }

    private var searchLine: some View {
        HStack(spacing: 14) {
            SearchField(
                text: $viewModel.query,
                focus: $searchFocused,
                voicePhase: voice.phase,
                voiceLevel: voice.level,
                onMicrophone: toggleVoice
            )
            if searchFocused || !viewModel.query.isEmpty || voice.isActive {
                Button("Vazgeç") {
                    voice.cancel()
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
            NoResultsView(query: viewModel.trimmedQuery, isDescription: viewModel.resultsAreDescription)
        } else if viewModel.hasOnlyRoots {
            RootSection(roots: viewModel.roots, typed: viewModel.resultsQuery, open: open)
        } else {
            SuggestionsList(
                suggestions: viewModel.suggestions,
                query: viewModel.resultsQuery,
                roots: viewModel.roots,
                reverseHits: viewModel.reverseHits,
                reverseIsWeak: viewModel.reverseIsWeak,
                open: open
            )
        }
    }

    /// A one-line voice notice ("nothing heard") under the search line; it
    /// clears itself after four seconds.
    private func voiceLine(_ line: String, for notice: VoiceSearchModel.Notice) -> some View {
        Text(line)
            .font(.lugat(.textItalic, 15, relativeTo: .subheadline))
            .foregroundStyle(Color.lead)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, DesignTokens.Spacing.page)
            .padding(.top, DesignTokens.Spacing.sm)
            .task(id: notice) {
                try? await Task.sleep(for: .seconds(4))
                guard !Task.isCancelled, voice.notice == notice else { return }
                voice.dismissNotice()
            }
    }

    /// The microphone: starts listening, or stops and keeps what was said.
    /// A spoken word that is a headword, or an inflection of one ("kitaplar"),
    /// opens that entry; anything else stays in the field with its suggestions.
    private func toggleVoice() {
        switch voice.phase {
        case .listening:
            voice.finish()
        case .preparing, .finishing:
            break
        case .idle:
            searchFocused = false
            Task {
                let spoken = await voice.listen { viewModel.query = $0 }
                guard let spoken, let word = await viewModel.spokenHeadword(for: spoken) else { return }
                voiceOpenCount += 1
                open(word)
            }
        }
    }

    private func open(_ word: String) {
        searchFocused = false
        path.append(word)
    }
}

/// Haptics for voice search: a light tap when listening starts, a tick when
/// it stops, a warning when nothing was heard, success when a word opens.
private struct VoiceFeedback: ViewModifier {
    let voice: VoiceSearchModel
    let openCount: Int

    func body(content: Content) -> some View {
        content
            .sensoryFeedback(.impact(weight: .light), trigger: voice.phase, condition: Self.startedListening)
            .sensoryFeedback(.selection, trigger: voice.phase, condition: Self.stoppedListening)
            .sensoryFeedback(.warning, trigger: voice.notice, condition: Self.heardNothing)
            .sensoryFeedback(.success, trigger: openCount)
    }

    private static func startedListening(_: VoiceSearchModel.Phase, _ new: VoiceSearchModel.Phase) -> Bool {
        new == .listening
    }

    private static func stoppedListening(_ old: VoiceSearchModel.Phase, _: VoiceSearchModel.Phase) -> Bool {
        old == .listening
    }

    private static func heardNothing(_: VoiceSearchModel.Notice?, _ new: VoiceSearchModel.Notice?) -> Bool {
        new == .nothingHeard
    }
}
