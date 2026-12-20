import Foundation
import Testing
@testable import LugatApp

@Suite struct ReverseDictionaryTests {
    static let reverse = ReverseDictionary(
        index: try! DefinitionIndex.bundled(),
        repository: TestSupport.repository,
        terms: DefinitionTerms(finder: RootFinder(index: try! AutocompleteIndex.loadBundled()))
    )

    @Test func findsAWordFromItsDefinition() async throws {
        let hits = try await Self.reverse.search("kalpte oluşan duyguların kaynağı")
        let first = try #require(hits.first)
        #expect(first.headword == "gönül")
        #expect(first.matchedTerms == 4)
        #expect(first.termCount == 4)
    }

    /// Paraphrases in other inflections than the definition uses: the roots match.
    @Test(arguments: [
        ("yağmurdan korunmak için kullanılan eşya", "şemsiye"),
        ("gözleri koruyan camlar", "gözlük"),
        ("iki yakayı birbirine bağlayan yapı", "köprü"),
        ("altmış dakikalık zaman", "saat"),
    ])
    func findsParaphrasedDescriptions(description: String, word: String) async throws {
        let hits = try await Self.reverse.search(description)
        let top = hits.prefix(5).map(\.headword)
        #expect(top.contains(word), "\(word) should be in the top 5, got \(top)")
    }

    @Test func marksTheSharedWordsOfTheDefinition() async throws {
        let hits = try await Self.reverse.search("kalpte oluşan duyguların kaynağı")
        let first = try #require(hits.first)
        let marked = first.segments.filter(\.isMatch).map(\.text)
        #expect(marked == ["kalpte", "oluşan", "duyguların", "kaynağı"])
        #expect(first.segments.map(\.text).joined() == first.definition, "segments rebuild the definition")
    }

    @Test func oneHitPerHeadword() async throws {
        let hits = try await Self.reverse.search("su geçirmez kumaş")
        #expect(Set(hits.map(\.entryId)).count == hits.count)
    }

    @Test func nothingForStopWordsAlone() async throws {
        #expect(try await Self.reverse.search("bir ve ile için").isEmpty)
    }
}

struct DefinitionTermsTests {
    static let terms = DefinitionTerms(finder: RootFinder(index: try! AutocompleteIndex.loadBundled()))

    @Test func reducesWordsToRootsAndDropsFunctionWords() {
        #expect(Self.terms.terms(in: "Kalpte oluşan duyguların kaynağı") == ["kalp", "oluşmak", "duygu", "kaynak"])
        #expect(Self.terms.terms(in: "bir şey için ve ile") == [])
    }
}

@MainActor
struct SearchReverseTests {
    @Test func strongHitsShareHalfTheWords() {
        func hit(_ word: String, _ matched: Int, of total: Int) -> DefinitionHit {
            DefinitionHit(headword: word, entryId: Int64(word.hashValue), senseNumber: 1, definition: "",
                          segments: [], matchedTerms: matched, termCount: total, score: 1)
        }
        let (strong, weak) = SearchViewModel.shown([hit("a", 3, of: 4), hit("b", 1, of: 4)], besideSuggestions: false)
        #expect(strong.map(\.headword) == ["a"])
        #expect(!weak)

        let (closest, isWeak) = SearchViewModel.shown([hit("b", 1, of: 4), hit("c", 1, of: 4)], besideSuggestions: false)
        #expect(closest.map(\.headword) == ["b", "c"])
        #expect(isWeak)
    }

    @Test func aDescriptionReplacesNoResultsWithDefinitions() async {
        let model = SearchViewModel(index: try! AutocompleteIndex.loadBundled(), debounce: .zero)
        await model.loadIdleContent(using: TestSupport.repository)
        model.query = "kalpte oluşan duyguların kaynağı"
        while model.resultsQuery != model.trimmedQuery { try? await Task.sleep(for: .milliseconds(5)) }
        #expect(model.resultsAreDescription)
        #expect(model.reverseHits.first?.headword == "gönül")
        #expect(!model.hasNoMatches)
    }
}
