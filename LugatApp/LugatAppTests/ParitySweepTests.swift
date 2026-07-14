import Foundation
import Testing
@testable import LugatApp

/// Broad parity sweep: for a set of varied headwords, the repository must return
/// the exact homograph and meaning counts recorded in the canonical database
/// (values read directly from gts.sqlite3), and every example must resolve its
/// author when the row has one. Catches accidental joins/filters that unit
/// fixtures on a couple of words would miss.
@Suite struct ParitySweepTests {
    static let repository = try! DictionaryRepository.bundled()

    struct Expectation: Sendable {
        let word: String
        let homographs: Int
        let meanings: Int
    }

    static let cases: [Expectation] = [
        .init(word: "kitap", homographs: 1, meanings: 3),
        .init(word: "göz", homographs: 1, meanings: 13),
        .init(word: "el", homographs: 3, meanings: 10),
        .init(word: "su", homographs: 2, meanings: 8),
        .init(word: "ev", homographs: 1, meanings: 4),
        .init(word: "ağaç", homographs: 1, meanings: 3),
        .init(word: "sevmek", homographs: 1, meanings: 5),
        .init(word: "güzel", homographs: 1, meanings: 12),
        .init(word: "Türk", homographs: 1, meanings: 2),
        .init(word: "bir", homographs: 1, meanings: 13),
        .init(word: "çocuk", homographs: 1, meanings: 7),
        .init(word: "kalp", homographs: 3, meanings: 9),
        .init(word: "dükkân", homographs: 1, meanings: 3),
        .init(word: "yıldız", homographs: 1, meanings: 7),
        .init(word: "deniz", homographs: 1, meanings: 5),
    ]

    @Test(arguments: cases)
    func wordMatchesDatabaseCounts(_ expected: Expectation) async throws {
        let entries = try await Self.repository.entries(matching: expected.word)
        #expect(entries.count == expected.homographs, "\(expected.word) homograph count")

        let totalMeanings = entries.reduce(0) { $0 + $1.meanings.count }
        #expect(totalMeanings == expected.meanings, "\(expected.word) meaning count")

        // Meanings are strictly ordered by anlam_sira within each homograph.
        for entry in entries {
            let orders = entry.meanings.map(\.meaning.order)
            #expect(orders == orders.sorted(), "\(expected.word) meanings ordered")
        }

        // Every example with a non-nil authorID must resolve an author.
        for entry in entries {
            for meaning in entry.meanings {
                for example in meaning.examples where example.example.authorID != nil {
                    #expect(example.author != nil, "\(expected.word) example author resolves")
                }
            }
        }
    }
}
