import SwiftUI
import WidgetKit

/// Lock Screen rectangle: label, word, and the start of the first meaning.
/// The system tints it, so it relies on weight and size, not color.
struct WordOfTheDayRectangularView: View {
    let word: DailyWord

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("GÜNÜN KELİMESİ")
                .font(.lugat(.textSemibold, 9.5, relativeTo: .caption2))
                .tracking(1.5)
                .lineLimit(1)
            Text(word.word)
                .font(.lugat(.displayBlack, 22, relativeTo: .headline))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .widgetAccentable()
            if let meaning = word.meaning {
                Text(meaning)
                    .font(.lugat(.text, 12, relativeTo: .caption))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
