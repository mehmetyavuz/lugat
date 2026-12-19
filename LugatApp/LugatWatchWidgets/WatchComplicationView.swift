import SwiftUI
import WidgetKit

/// Picks the layout per family. Tinted faces recolor everything, so the
/// brand rests on shape (the L with its thumb-index notch, the double rule)
/// and the cherry parts are marked accentable rather than relied on.
struct WatchComplicationView: View {
    let entry: WordEntry

    @Environment(\.widgetFamily) private var family
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @Environment(\.showsWidgetContainerBackground) private var showsBackground

    var body: some View {
        let word = entry.word ?? .sample
        content(word)
            .widgetURL(entry.word.map { DeepLink.entryURL(for: $0.word) })
            // Shown only in the Smart Stack; faces remove it.
            .containerBackground(for: .widget) { WatchPalette.stackPage }
    }

    @ViewBuilder
    private func content(_ word: DailyWord) -> some View {
        switch family {
        case .accessoryInline:
            // Inline complications use the system font.
            Text("Lügat · \(word.word)")
        case .accessoryCircular:
            WatchCircularMark(date: entry.date)
        case .accessoryCorner:
            WatchLetterMark(size: 24)
                .widgetLabel {
                    // The system uppercases curved labels in the device's
                    // locale, which turns "isim" into "ISIM"; uppercasing
                    // in Turkish first keeps the dot on İ.
                    Text(TurkishText.upper(word.property.map { "\(word.word) · \($0)" } ?? word.word))
                }
        default:
            rectangular(word)
        }
    }

    /// Shows as many definition lines as fit: two, then one, then one under
    /// a smaller word, then none (larger Dynamic Type sizes). Always-On hides
    /// the definition and lightens the word.
    private func rectangular(_ word: DailyWord) -> some View {
        ViewThatFits(in: .vertical) {
            rectangularContent(word, wordSize: 20, definitionLines: 2)
            rectangularContent(word, wordSize: 20, definitionLines: 1)
            rectangularContent(word, wordSize: 17, definitionLines: 1)
            rectangularContent(word, wordSize: 20, definitionLines: 0)
        }
    }

    private func rectangularContent(_ word: DailyWord, wordSize: CGFloat, definitionLines: Int) -> some View {
        WatchWordOfTheDayContent(word: word, wordSize: wordSize, labelSize: 8.5, definitionSize: 11.5,
                                 definitionLines: definitionLines, showsProperty: showsBackground,
                                 isLuminanceReduced: isLuminanceReduced)
    }
}
