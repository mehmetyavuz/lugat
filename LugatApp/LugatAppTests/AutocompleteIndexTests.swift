import Foundation
import Testing
@testable import LugatApp

struct TurkishTextTests {
    @Test func lowercasesWithTurkishLocale() {
        // Dotted capital İ folds to plain i (not "i̇" with a combining dot).
        #expect(TurkishText.fold("İstanbul") == "istanbul")
        // Turkish dotless casing: capital I lowercases to ı.
        #expect(TurkishText.fold("IĞDIR") == "ığdır")
    }

    @Test func collapsesCircumflexVowels() {
        #expect(TurkishText.fold("DÜKKÂN") == "dükkan")
        #expect(TurkishText.fold("âciz") == "aciz")
        #expect(TurkishText.fold("hâlâ") == "hala")
    }

    @Test func leavesOtherTurkishLettersIntact() {
        #expect(TurkishText.fold("gözlük") == "gözlük")
        #expect(TurkishText.fold("çiğ") == "çiğ")
    }
}

@Suite struct AutocompleteIndexTests {
    static let index = try! AutocompleteIndex.loadBundled()

    @Test func loadsAllWords() {
        // autocomplete.json ships 92,408 rows.
        #expect(Self.index.count == 92_408)
    }

    @Test func prefixMatchesAndSurfacesExactWord() {
        let hits = Self.index.suggestions(for: "kitap")
        #expect(hits.contains("kitap"))
        // Alphabetical source order puts the exact word first.
        #expect(hits.first == "kitap")
        #expect(hits.count <= 10)
    }

    @Test func capsAtTenResults() {
        #expect(Self.index.suggestions(for: "a").count == 10)
        #expect(Self.index.suggestions(for: "kita").count <= 10)
    }

    @Test func circumflexQueryMatchesAccentedHeadword() {
        // Typing without the circumflex still finds the accented word — the job
        // the old autocompleteSapka.json map did.
        #expect(Self.index.suggestions(for: "aciz").contains("âciz"))
        #expect(Self.index.suggestions(for: "hala").contains("hâlâ"))
    }

    @Test func turkishCasingFindsDottedCapital() {
        #expect(Self.index.suggestions(for: "istanbul").contains("İstanbul"))
    }

    @Test func resultsAreDeduplicated() {
        let hits = Self.index.suggestions(for: "göz", limit: 10)
        #expect(Set(hits).count == hits.count)
    }

    @Test func emptyOrWhitespaceQueryReturnsNothing() {
        #expect(Self.index.suggestions(for: "").isEmpty)
        #expect(Self.index.suggestions(for: "   ").isEmpty)
    }

    @Test func unknownPrefixReturnsNothing() {
        #expect(Self.index.suggestions(for: "qwxz").isEmpty)
    }
}
