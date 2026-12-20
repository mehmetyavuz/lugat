import Foundation
import Testing
@testable import LugatApp

@Suite struct RootFinderTests {
    static let finder = RootFinder(index: try! AutocompleteIndex.loadBundled())

    @Test(arguments: [
        ("kitaplarımızdan", "kitap"),
        ("evlerimizde", "ev"),
        ("çocuklarınızın", "çocuk"),
        ("Kitaplar", "kitap"),
        ("İstanbul'dan", "İstanbul"),
        ("kitapçılar", "kitapçı"),
    ])
    func findsNounRoots(word: String, root: String) {
        #expect(Self.finder.roots(of: word) == [root])
    }

    /// Consonant softening (ağaç → ağacı), dropped vowels (burun → burnu),
    /// doubled consonants (hak → hakkı) and ğ/k alternation.
    @Test(arguments: [
        ("ağacı", "ağaç"),
        ("renginden", "renk"),
        ("burnunu", "burun"),
        ("oğlunu", "oğul"),
        ("isminiz", "isim"),
        ("göğsüne", "göğüs"),
    ])
    func undoesSoundChanges(word: String, root: String) {
        #expect(Self.finder.roots(of: word) == [root])
    }

    @Test(arguments: [
        ("gidiyorum", "gitmek"),
        ("diyor", "demek"),
        ("yiyorum", "yemek"),
        ("anlıyorsun", "anlamak"),
        ("gelmeyecekmişsin", "gelmek"),
        ("sevdiklerimizden", "sevmek"),
        ("yapamıyorum", "yapmak"),
        ("düşündüklerimizi", "düşünmek"),
        ("istemiyorlar", "istemek"),
        ("söyledim", "söylemek"),
    ])
    func findsVerbInfinitives(word: String, root: String) {
        #expect(Self.finder.roots(of: word) == [root])
    }

    /// Suffix order rules out a longer wrong root: "-yor" never follows a
    /// noun ("bakı", "gidi" are headwords), an aorist "-r" isn't followed by
    /// a possessive ("çocukla-r-ınız"), and only short verbs soften t → d.
    @Test(arguments: [
        ("bakıyorum", "bakmak"),
        ("yazıyordu", "yazmak"),
        ("koşuyorlardı", "koşmak"),
        ("çocuklarınızın", "çocuk"),
        ("ağaçlarda", "ağaç"),
        ("koşturdular", "koşturmak"),
        ("kitab", "kitap"),
    ])
    func prefersTheRootTheSuffixOrderAllows(word: String, root: String) {
        #expect(Self.finder.roots(of: word) == [root])
    }

    /// The noun copula: "güzeldi", "evdeyim".
    @Test(arguments: [("güzeldi", "güzel"), ("evdeyim", "ev"), ("kalemler", "kalem")])
    func readsTheCopula(word: String, root: String) {
        #expect(Self.finder.roots(of: word) == [root])
    }

    @Test(arguments: ["kitapx", "kitapç", "kitapl"])
    func rejectsLeftoversThatAreNoSuffix(word: String) {
        #expect(Self.finder.roots(of: word).isEmpty)
    }

    /// Headwords ("ağzından" and "kuşlar" are TDK entries), phrases, noise.
    @Test(arguments: ["kitap", "ağzından", "kuşlar", "gönül bağı", "xqzw", "ev"])
    func findsNothingForHeadwordsPhrasesAndNoise(word: String) {
        #expect(Self.finder.roots(of: word).isEmpty)
    }

    @Test func infinitiveFollowsVowelHarmony() {
        #expect(RootFinder.infinitive(after: "yap") == "mak")
        #expect(RootFinder.infinitive(after: "gel") == "mek")
        #expect(RootFinder.infinitive(after: "gör") == "mek")
        #expect(RootFinder.infinitive(after: "oku") == "mak")
    }

    @Test func rootRowMarksTheSharedBeginning() {
        #expect(RootRow.sharedLength("kitap", "kitaplarımızdan") == 5)
        #expect(RootRow.sharedLength("renk", "renginden") == 3)
        #expect(RootRow.sharedLength("gitmek", "gidiyorum") == 2)
        #expect(RootRow.sharedLength("İstanbul", "istanbul'dan") == 8)
    }
}

@MainActor
struct SearchRootTests {
    static let index = try! AutocompleteIndex.loadBundled()

    private func settle(_ model: SearchViewModel) async {
        while model.resultsQuery != model.trimmedQuery { try? await Task.sleep(for: .milliseconds(5)) }
    }

    @Test func anInflectionWithNoSuggestionsShowsOnlyItsRoot() async {
        let model = SearchViewModel(index: Self.index, debounce: .zero)
        model.query = "kitaplarımızdan"
        await settle(model)
        #expect(model.suggestions.isEmpty)
        #expect(model.roots == ["kitap"])
        #expect(model.hasOnlyRoots)
        #expect(!model.hasNoMatches)
    }

    @Test func aHeadwordGetsNoRootSection() async {
        let model = SearchViewModel(index: Self.index, debounce: .zero)
        model.query = "kitap"
        await settle(model)
        #expect(model.roots.isEmpty)
        #expect(!model.suggestions.isEmpty)
    }

    @Test func voiceOpensTheRootOfASpokenInflection() async {
        let model = SearchViewModel(index: Self.index, debounce: .zero)
        #expect(await model.spokenHeadword(for: "kitaplar") == "kitap")
        #expect(await model.spokenHeadword(for: "gönül") == "gönül")
        #expect(await model.spokenHeadword(for: "xqzw") == nil)
    }
}
