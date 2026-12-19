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

    @Test func wordOfTheDayCarriesItsFirstTwoMeanings() async throws {
        // The medium widget falls back to the second meaning when the first has
        // no example. Check it against the full entry on a word that has two.
        let start = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 12)))
        for offset in 0..<60 {
            let date = start.addingTimeInterval(Double(offset) * 86_400)
            let daily = try #require(try await Self.repository.wordOfTheDay(for: date))
            let entry = try #require(try await Self.repository.entry(id: daily.id))
            guard entry.meanings.count >= 2 else { continue }
            #expect(daily.meaning == entry.meanings[0].meaning.text)
            #expect(daily.secondMeaning == entry.meanings[1].meaning.text)
            return
        }
        Issue.record("no word of the day with two meanings in 60 days")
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

    @Test func scatteredOffsetIsABijection() {
        for count in [1, 2, 3, 7, 64, 1_000, 4_097] {
            let offsets = (0..<count).map { DictionaryRepository.scatteredOffset(day: $0, count: count) }
            #expect(Set(offsets) == Set(0..<count), "count \(count)")
        }
    }

    @Test func consecutiveDaysNeitherRepeatNorMarch() {
        // The real pool holds ~74k eligible words; any run shorter than that
        // must be all distinct, and neighbors must not be neighboring rows
        // (the old `dayIndex % count` scheme stepped by exactly one).
        let count = 74_091
        let offsets = (9_000..<12_000).map { DictionaryRepository.scatteredOffset(day: $0, count: count) }
        #expect(Set(offsets).count == offsets.count)
        let adjacent = zip(offsets, offsets.dropFirst()).filter { abs($0 - $1) <= 3 }
        #expect(adjacent.count <= 1)
    }

    @Test func aMonthOfDailyWordsHasNoRepeats() async throws {
        let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
        var ids: [Int64] = []
        for day in 0..<30 {
            let daily = try #require(try await Self.repository.wordOfTheDay(for: start.addingTimeInterval(Double(day) * 86_400)))
            ids.append(daily.id)
        }
        #expect(Set(ids).count == ids.count)
    }
}
