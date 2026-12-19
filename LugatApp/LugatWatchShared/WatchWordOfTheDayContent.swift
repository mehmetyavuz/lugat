import SwiftUI
import WidgetKit

/// "GÜNÜN KELİMESİ" over a double rule, the word, and its first meaning.
/// Shared by the app's card, the rectangular complication and the Smart
/// Stack widget, so all three read the same.
struct WatchWordOfTheDayContent: View {
    let word: DailyWord
    var wordSize: CGFloat = 22
    var labelSize: CGFloat = 9.5
    var definitionSize: CGFloat = 13
    /// 0 hides the definition.
    var definitionLines = 2
    /// Shows the property ("isim") at the label's trailing edge.
    var showsProperty = false
    /// Always-On: hide the definition and lighten the word.
    var isLuminanceReduced = false

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(alignment: .firstTextBaseline) {
                Text("GÜNÜN KELİMESİ")
                    .font(.watchSerif(labelSize, weight: .textSemibold, relativeTo: .caption2))
                    .tracking(labelSize * 0.14)
                    .foregroundStyle(WatchPalette.cherry)
                    .widgetAccentable()
                Spacer(minLength: 4)
                if showsProperty, let property = word.property {
                    Text(property)
                        .font(.watchSerif(labelSize + 1.5, weight: .textItalic, relativeTo: .caption2))
                        .foregroundStyle(WatchPalette.lead)
                }
            }
            .lineLimit(1)
            DoubleRule(color: WatchPalette.ink.opacity(0.6))
                .padding(.bottom, 2)
                .widgetAccentable()

            Text(word.word)
                .font(.watchSerif(wordSize, weight: isLuminanceReduced ? .text : .textSemibold, relativeTo: .headline))
                .foregroundStyle(WatchPalette.ink.opacity(isLuminanceReduced ? 0.7 : 1))
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            if !isLuminanceReduced, definitionLines > 0, let meaning = word.meaning {
                Text(meaning)
                    .font(.watchSerif(definitionSize, relativeTo: .footnote))
                    .foregroundStyle(WatchPalette.ink.opacity(0.9))
                    .lineLimit(definitionLines)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
