import Foundation
import Testing
@testable import LugatApp

@Suite struct WordOfTheDayTests {
    static let repository = TestSupport.repository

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

    @Test func wordOfTheDayCarriesItsSecondMeaning() async throws {
        // 19 Dec 2026 is "burunlu": three meanings, no example on the first.
        let date = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 12)))
        let daily = try #require(try await Self.repository.wordOfTheDay(for: date))
        #expect(daily.word == "burunlu")
        #expect(daily.example == nil)
        #expect(daily.meaning == "Herhangi bir biçimde burnu olan")
        #expect(daily.secondMeaning == "Çıkıntısı olan")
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
