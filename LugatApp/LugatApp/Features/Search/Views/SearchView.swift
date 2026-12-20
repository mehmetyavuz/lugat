import SwiftUI

/// The home and search screen. A running head and the search line sit on top;
/// below, the idle page (word of the day, favorites, history) or the live
/// suggestions. Owns the navigation, so word rows open by value without iOS
/// list chevrons: on iPhone (compact width) a stack that pushes the entry; on
/// iPad (regular width) a split view with this page as the sidebar and the
/// entry beside it, opening on the word of the day; on an open folding iPhone
/// a book, with this page and the entry as its two pages.
struct SearchView: View {
    @State private var viewModel: SearchViewModel
    /// Compact width: the stack over this page.
    @State private var path = NavigationPath()
    /// Regular width: the word open in the detail column (nil: word of the day),
    /// and the detail's own stack for links inside an entry.
    @State private var selection: String?
    @State private var detailPath = NavigationPath()
    /// The word opened last, carried over when the size class changes.
    @State private var lastOpened: String?
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.spansFold) private var spansFold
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
        Group {
            if sizeClass != .regular {
                stackView
            } else if #available(iOS 27.1, *), spansFold {
                bookView
            } else {
                splitView
            }
        }
        .tint(.ink)
        .onOpenURL { url in
            guard let word = DeepLink.headword(from: url) else { return }
            lastOpened = word
            if sizeClass == .regular {
                selection = word
                detailPath = NavigationPath()
            } else {
                searchFocused = false
                path = NavigationPath([word])
            }
        }
        .onChange(of: sizeClass) { _, newClass in
            // Keep the open word when the iPad window narrows or widens, and
            // when a folding iPhone opens or closes.
            if newClass == .regular {
                selection = path.isEmpty ? nil : lastOpened
                detailPath = NavigationPath()
            } else {
                path = selection.map { NavigationPath([$0]) } ?? NavigationPath()
            }
        }
    }

    /// iPhone, and iPad in Slide Over or a narrow split: the page pushes entries.
    private var stackView: some View {
        NavigationStack(path: $path) {
            sidebarPage
                .navigationDestination(for: String.self) { word in
                    EntryDetailView(headword: word)
                }
                .navigationDestination(for: Proverb.self) { proverb in
                    ProverbDetailView(proverb: proverb)
                }
        }
    }

    /// iPad: the page as the sidebar, the open entry beside it.
    private var splitView: some View {
        NavigationSplitView {
            sidebarPage
                .navigationSplitViewColumnWidth(min: 320, ideal: 360, max: 400)
                .environment(\.selectedHeadword, selection ?? viewModel.wordOfTheDay?.word)
        } detail: {
            detailStack
        }
        .navigationSplitViewStyle(.balanced)
    }

    /// A folding iPhone, open: a book. The search page and the entry are its
    /// two pages, and the system sets them on either side of the fold, so
    /// nothing is printed across it. Held upright with the fold lying
    /// across, the pages sit one above the other. Each page is about an
    /// iPhone wide and is set like one (`isBookPage`).
    @available(iOS 27.1, *)
    private var bookView: some View {
        ArrangementView {
            sidebarPage
                .environment(\.selectedHeadword, selection ?? viewModel.wordOfTheDay?.word)
        } secondary: {
            detailStack
        }
        .arrangementViewStyle(.split.axes([.horizontal, .vertical]))
        .environment(\.isBookPage, true)
        // The paper runs through the gutter between the pages.
        .screenCanvas()
    }

    /// The entry beside the search page (iPad, open book), with its own
    /// stack for links inside an entry.
    private var detailStack: some View {
        NavigationStack(path: $detailPath) {
            detailRoot
                .navigationDestination(for: String.self) { word in
                    EntryDetailView(headword: word)
                }
                .navigationDestination(for: Proverb.self) { proverb in
                    ProverbDetailView(proverb: proverb)
                }
        }
    }

    /// The detail column's first page: the open word, else the word of the
    /// day (not recorded in history: the user didn't look it up).
    @ViewBuilder
    private var detailRoot: some View {
        if let selection {
            EntryDetailView(headword: selection)
                .id(selection)
        } else if let daily = viewModel.wordOfTheDay {
            EntryDetailView(
                headword: daily.word,
                kicker: TurkishText.upper("Günün kelimesi"),
                recordsHistory: false
            )
            .id(daily.word)
        } else {
            PageMessage(title: "Lügat", message: "Aramaya başlamak için soldan bir kelime yazın.")
                .screenCanvas()
        }
    }

    /// The search page with its launch work: focus, idle content, shortcuts.
    private var sidebarPage: some View {
        page
            .screenCanvas()
            .navigationTitle("Lügat")
            .toolbar(.hidden, for: .navigationBar)
            .background { focusShortcut }
            .task {
                // Focus the search line once at launch. Setting focus in the
                // first frame is dropped while the stack is still appearing,
                // so wait a beat.
                guard !didFocusOnLaunch else { return }
                didFocusOnLaunch = true
                try? await Task.sleep(for: .milliseconds(350))
                // Opened from a widget straight into a word: leave the keyboard down.
                if path.isEmpty, selection == nil { searchFocused = true }
            }
            .task { await viewModel.loadIdleContent(using: repository) }
    }

    /// ⌘F focuses the search line (a hardware keyboard on iPad). Invisible:
    /// a hidden button would lose its shortcut.
    private var focusShortcut: some View {
        Button("Ara") { searchFocused = true }
            .keyboardShortcut("f", modifiers: .command)
            .opacity(0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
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
        // Esc, like "Vazgeç": clears the query, then leaves the field.
        .onKeyPress(.escape) {
            if !viewModel.query.isEmpty {
                voice.cancel()
                viewModel.query = ""
            } else {
                searchFocused = false
            }
            return .handled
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

    /// Opens `word`: pushed on iPhone; on iPad, shown beside the page with
    /// the search line kept focused, so the next word can be typed at once.
    /// The open book is short, and the keyboard would cover half of the
    /// entry, so there it goes away and the suggestions stay to pick from.
    private func open(_ word: String) {
        lastOpened = word
        if sizeClass == .regular {
            selection = word
            detailPath = NavigationPath()
            if spansFold { searchFocused = false }
        } else {
            searchFocused = false
            path.append(word)
        }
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
