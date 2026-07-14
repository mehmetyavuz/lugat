import Foundation
import Testing
@testable import LugatApp

@Suite struct WordOfTheDayTests {
    static let repository = try! DictionaryRepository.bundled()

    @Test func dayIndexAdvancesByOnePerDay() {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let epoch = Date(timeIntervalSinceReferenceDate: 0)
        #expect(DictionaryRepository.dayIndex(for: epoch, calendar: utc) == 0)
        #expect(DictionaryRepository.dayIndex(for: epoch.addingTimeInterval(86_400), calendar: utc) == 1)
        // Same day, later hour → same index.
        #expect(DictionaryRepository.dayIndex(for: epoch.addingTimeInterval(3_600), calendar: utc) == 0)
    }

    @Test func sameDayYieldsSameWord() async throws {
        let date = Date(timeIntervalSinceReferenceDate: 800_000_000)
        let first = try await Self.repository.wordOfTheDay(for: date)
        let second = try await Self.repository.wordOfTheDay(for: date)
        #expect(first != nil)
        #expect(first?.id == second?.id)
    }

    @Test func wordOfTheDayIsARealEntryWithMeanings() async throws {
        let daily = try #require(try await Self.repository.wordOfTheDay(for: Date(timeIntervalSinceReferenceDate: 800_000_000)))
        #expect(daily.meaning?.isEmpty == false)

        // It resolves to a real headword that has meanings (not a proverb/proper noun stub).
        let entries = try await Self.repository.entries(matching: daily.word)
        #expect(!entries.isEmpty)
        #expect(entries.contains { !$0.meanings.isEmpty })
    }

    @Test func differentDaysCanRotate() async throws {
        // Sampling a spread of days should surface more than one distinct word
        // (guards against a constant/degenerate selection).
        var ids = Set<Int64>()
        for day in stride(from: 0, through: 3000, by: 300) {
            let date = Date(timeIntervalSinceReferenceDate: Double(day) * 86_400)
            if let daily = try await Self.repository.wordOfTheDay(for: date) {
                ids.insert(daily.id)
            }
        }
        #expect(ids.count > 1)
    }
}
