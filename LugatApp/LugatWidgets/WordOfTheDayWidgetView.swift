import SwiftUI
import WidgetKit

/// Chooses the layout for the widget's family and placement.
///
/// Where the system removes the container background (StandBy, the CarPlay
/// dashboard) the paper identity steps back: system type and colors, the
/// word and its first meaning only, with the accent kept on the label.
struct WordOfTheDayWidgetView: View {
    let entry: WordEntry

    @Environment(\.widgetFamily) private var family
    @Environment(\.showsWidgetContainerBackground) private var showsBackground

    var body: some View {
        let word = entry.word ?? .sample
        content(word)
            .widgetURL(entry.word.map { DeepLink.entryURL(for: $0.word) })
            .containerBackground(for: .widget) { Color.canvas }
    }

    @ViewBuilder
    private func content(_ word: DailyWord) -> some View {
        switch family {
        case .accessoryInline:
            Text("Lügat · \(word.word)")
        case .accessoryRectangular:
            WordOfTheDayRectangularView(word: word)
        case .systemMedium where showsBackground:
            WordOfTheDayMediumView(word: word)
        default:
            if showsBackground {
                WordOfTheDaySmallView(word: word)
            } else {
                WordOfTheDayPlainView(word: word)
            }
        }
    }
}
