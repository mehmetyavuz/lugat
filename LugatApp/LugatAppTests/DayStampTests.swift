import Foundation
import Testing
@testable import LugatApp

@Suite struct DayStampTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return calendar
    }

    @Test func formatsWeekdayAndDayInTurkish() throws {
        let date = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 12)))
        #expect(DayStamp.short(date, calendar: calendar) == "CMT 19")
    }

    @Test func uppercasesTurkishLetters() throws {
        // Wednesday, "Çar": the cedilla survives uppercasing.
        let date = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 12)))
        #expect(DayStamp.short(date, calendar: calendar) == "ÇAR 23")
    }
}
