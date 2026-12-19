import Foundation
import WidgetKit

struct WordEntry: TimelineEntry {
    let date: Date
    /// Nil only if the dictionary could not be read.
    let word: DailyWord?
}

/// Builds a timeline of upcoming words of the day, one entry per local
/// midnight, from the dictionary in the containing app's bundle. The word is
/// chosen by the same deterministic rule as the app's card, so both agree.
struct WordOfTheDayProvider: TimelineProvider {
    /// Days to schedule ahead; WidgetKit asks again after the last one.
    static let daysAhead = 3

    func placeholder(in context: Context) -> WordEntry {
        WordEntry(date: .now, word: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (WordEntry) -> Void) {
        if context.isPreview {
            completion(WordEntry(date: .now, word: .sample))
            return
        }
        nonisolated(unsafe) let completion = completion
        Task {
            let entries = await Self.entries(from: .now, days: 1)
            completion(entries.first ?? WordEntry(date: .now, word: .sample))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WordEntry>) -> Void) {
        nonisolated(unsafe) let completion = completion
        Task {
            let entries = await Self.entries(from: .now, days: Self.daysAhead)
            completion(Timeline(entries: entries, policy: .atEnd))
        }
    }

    /// One entry for now, then one at each following local midnight.
    static func entries(from start: Date, days: Int, calendar: Calendar = .current) async -> [WordEntry] {
        guard let repository = try? DictionaryRepository.bundled() else {
            return [WordEntry(date: start, word: nil)]
        }
        let today = calendar.startOfDay(for: start)
        var entries: [WordEntry] = []
        for offset in 0..<max(days, 1) {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            let word = try? await repository.wordOfTheDay(for: day)
            entries.append(WordEntry(date: offset == 0 ? start : day, word: word))
        }
        return entries
    }
}

extension DailyWord {
    /// Real dictionary content for previews and the gallery placeholder.
    static let sample = DailyWord(
        id: 0,
        word: "gönül",
        meaning: "Sevgi, istek, düşünüş, anma, hatır vb. kalpte oluşan duyguların kaynağı",
        property: "isim",
        example: "Gönüllerin birbirine kaynaştığı o günler millî bayramlarımızdan biriydi.",
        exampleAuthor: "Orhan Seyfi Orhon"
    )
}
