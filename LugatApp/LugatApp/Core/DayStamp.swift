import Foundation

/// Short Turkish day stamps for small surfaces such as the watch's circular
/// complication: "CMT 19", "PAZ 20".
enum DayStamp {
    private static let locale = Locale(identifier: "tr_TR")

    /// Three-letter weekday and day of month, uppercased the Turkish way.
    static func short(_ date: Date, calendar: Calendar = .current) -> String {
        var calendar = calendar
        calendar.locale = locale
        let weekday = calendar.shortWeekdaySymbols[calendar.component(.weekday, from: date) - 1]
        let day = calendar.component(.day, from: date)
        return "\(TurkishText.upper(weekday)) \(day)"
    }
}
