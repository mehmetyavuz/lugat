import Foundation
import Testing
@testable import LugatApp

/// Parity tests: every expected value below was read directly from the
/// canonical `gts.sqlite3` with the sqlite3 CLI (the same data the old app
/// renders), so a pass means the new data layer reproduces old-app content.
@Suite struct DictionaryRepositoryTests {
    static let repository = try! DictionaryRepository.bundled()

    @Test func entryCountMatchesKnownDatabase() async throws {
        let count = try await Self.repository.entryCount()
        #expect(count == 92_406)
    }

    @Test func kitapFullGraph() async throws {
        let results = try await Self.repository.entries(matching: "kitap")
        #expect(results.count == 1)
        let detail = try #require(results.first)

        let entry = detail.entry
        #expect(entry.id == 27_874)
        #expect(entry.word == "kitap")
        #expect(entry.flattenedWord == "kitap")
        #expect(entry.homographIndex == 0)
        #expect(entry.language == "Arapça kitāb")
        #expect(entry.displayLanguage == "Arapça kitāb")
        #expect(entry.pronunciation == nil)
        #expect(entry.prefix == nil)
        #expect(entry.suffix == "bı")
        #expect(entry.isPlural == false)
        #expect(entry.isProperNoun == false)
        #expect(entry.compounds?.hasPrefix("kitap açacağı, kitap cebi") == true)
        #expect(entry.compounds?.hasSuffix("şiir kitabı") == true)

        let meanings = detail.meanings.map(\.meaning)
        #expect(meanings.map(\.id) == [52_009, 52_010, 52_011])
        #expect(meanings.map(\.order) == [1, 2, 3])
        #expect(meanings[0].text
            == "Ciltli veya ciltsiz olarak bir araya getirilmiş, basılı veya yazılı kâğıt yaprakların bütünü")
        #expect(meanings[1].text == "Herhangi bir konuda yazılmış eser")
        #expect(meanings[2].text == "Kutsal kitap")

        let first = try #require(detail.meanings.first)
        #expect(first.properties.map(\.id) == [19])
        #expect(first.properties.first?.shortName == "a.")
        #expect(first.properties.first?.fullName == "isim")

        #expect(first.examples.count == 1)
        let exampleDetail = try #require(first.examples.first)
        #expect(exampleDetail.example.id == 9_889)
        #expect(exampleDetail.example.order == 1)
        #expect(exampleDetail.example.text
            == "Ama ben, bir kitap üzerine bir fikir edinmek istedim mi o kitabı kendim okurum.")
        #expect(exampleDetail.author?.id == 42)
        #expect(exampleDetail.author?.fullName == "Nurullah Ataç")
        #expect(exampleDetail.author?.shortName == "N. Ataç")

        // Meanings 2 and 3: one example / no example, no properties.
        #expect(detail.meanings[1].examples.count == 1)
        #expect(detail.meanings[1].properties.isEmpty)
        #expect(detail.meanings[2].examples.isEmpty)
        #expect(detail.meanings[2].properties.isEmpty)

        // Proverb order must match the old app, which fetched
        // `atasozu WHERE madde_id IN (…)` → atasozu.madde_id ascending.
        #expect(detail.proverbs.map(\.id) == [27_875, 27_876, 27_877, 27_878, 27_879, 27_880])
        #expect(detail.proverbs.map(\.text) == [
            "kitap (veya kitaplar) devirmek (veya devretmek)",
            "kitaba el basmak",
            "kitaba (veya kitabına) uydurmak",
            "kitabı kapamak",
            "kitabında yer almamak",
            "kitapta yeri olmak",
        ])
    }

    @Test func homographsReturnAllEntriesInOrder() async throws {
        let results = try await Self.repository.entries(matching: "Avar")
        #expect(results.map(\.entry.id) == [76_373, 92_032])
        #expect(results.map(\.entry.homographIndex) == [1, 2])
        #expect(results.allSatisfy { $0.meanings.count == 1 })
    }

    @Test func meaningsOrderedBySiraNotRowid() async throws {
        // madde 10046 "başlamak": rowid order disagrees with anlam_sira here —
        // an old-app bug we must not reproduce.
        let detail = try #require(try await Self.repository.entry(id: 10_046))
        #expect(detail.entry.word == "başlamak")
        #expect(detail.meanings.map(\.meaning.order) == [1, 2, 3, 4, 5])
        #expect(detail.meanings.map(\.meaning.id) == [16_928, 16_929, 16_930, 9_363, 9_364])
    }

    @Test func proverbDetailLoadsOwnMeaning() async throws {
        let detail = try #require(
            try await Self.repository.proverbEntry(matching: "damlaya damlaya göl olur"))
        #expect(detail.entry.id == 16_311)
        #expect(detail.meanings.count == 1)
        let meaning = try #require(detail.meanings.first)
        #expect(meaning.meaning.id == 21_214)
        // Meaning texts keep the raw backtick inline markup from the data.
        #expect(meaning.meaning.text
            == "`azar azar olagelen şeyler birikerek önemli bir niceliğe ulaşacağı için küçümsenmemelidir` anlamında kullanılan bir söz")
        #expect(meaning.examples.isEmpty)
    }

    @Test func proverbEntryWithNoMeaningsDoesNotCrash() async throws {
        // madde 27115 "köpeksiz sürüye kurt girer" claims anlam_say=1 but has
        // zero anlam rows; the old app crashed rendering it.
        let detail = try #require(try await Self.repository.proverbEntry(id: 27_115))
        #expect(detail.entry.word == "köpeksiz sürüye kurt girer")
        #expect(detail.meanings.isEmpty)
    }

    @Test func multipleExamplesKeepSiraOrderWithAuthors() async throws {
        // madde 6795 "adam yerine (veya hesabına) koymak": one meaning, two
        // examples, each with a distinct author.
        let detail = try #require(
            try await Self.repository.entries(matching: "adam yerine (veya hesabına) koymak").first)
        let meaning = try #require(detail.meanings.first)
        #expect(meaning.meaning.id == 954)
        #expect(meaning.examples.map(\.example.id) == [15_385, 15_386])
        #expect(meaning.examples.map(\.example.order) == [1, 2])
        #expect(meaning.examples[0].example.text
            == "Anasını durmadan, nefes aldırmadan azarlıyor, babasını adam yerine koymuyor, ağzını açarken susturuyordu.")
        #expect(meaning.examples[0].author?.shortName == "R. H. Karay")
        #expect(meaning.examples[0].author?.fullName == "Refik Halit Karay")
        #expect(meaning.examples[1].author?.shortName == "M. Ş. Esendal")
    }

    @Test func exampleWithNullAuthorIsStillReturned() async throws {
        // madde 6170 "a'dan z'ye (kadar)": its single example has yazar_id NULL.
        // The old app rendered the quote with no author; the example must not vanish.
        let detail = try #require(
            try await Self.repository.entries(matching: "a'dan z'ye (kadar)").first)
        let meaning = try #require(detail.meanings.first)
        let example = try #require(meaning.examples.first)
        #expect(example.example.id == 15_120)
        #expect(example.example.text == "Evini a'dan z'ye değiştirdi.")
        #expect(example.author == nil)
    }

    @Test func multiplePropertiesOrderedById() async throws {
        // madde 6149 "adli polis" meaning has two properties: isim (19), hukuk (51).
        let detail = try #require(try await Self.repository.entry(id: 6_149))
        let meaning = try #require(detail.meanings.first)
        #expect(meaning.properties.map(\.id) == [19, 51])
        #expect(meaning.properties.map(\.shortName) == ["a.", "huk."])
        #expect(meaning.properties.map(\.fullName) == ["isim", "hukuk"])
    }

    @Test func pronunciationAndForeignOriginPopulated() async throws {
        // madde 34 "dumur": foreign origin with a populated pronunciation.
        let detail = try #require(try await Self.repository.entry(id: 34))
        #expect(detail.entry.word == "dumur")
        #expect(detail.entry.language == "Arapça dumūr")
        #expect(detail.entry.displayLanguage == "Arapça dumūr")
        #expect(detail.entry.pronunciation == "dumu:ru")
        #expect(detail.meanings.map(\.meaning.text) == ["Körelme"])
    }

    @Test func circumflexHeadwordFetchesByExactText() async throws {
        // madde 304 "dükkân": circumflex in the headword; exact-text lookup finds
        // it by `madde`. Note madde_duz is inconsistently folded — "dukkân" keeps
        // the circumflex â while ü→u (one of ~700 such rows). Phase 2 search must
        // not assume madde_duz is fully ASCII-folded.
        let detail = try #require(try await Self.repository.entries(matching: "dükkân").first)
        #expect(detail.entry.id == 304)
        #expect(detail.entry.flattenedWord == "dukkân")
        #expect(detail.entry.language == "Arapça dukkān")
    }

    @Test func unknownWordReturnsEmpty() async throws {
        let results = try await Self.repository.entries(matching: "selfie")
        #expect(results.isEmpty)
    }

    @Test func nativeWordLanguageIsEmptyStringNormalizedToNil() async throws {
        let results = try await Self.repository.entries(matching: "göz")
        let detail = try #require(results.first)
        #expect(detail.entry.id == 26_260)
        #expect(detail.entry.language == "")
        #expect(detail.entry.displayLanguage == nil)
    }
}
