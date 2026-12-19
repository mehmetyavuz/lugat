import SwiftUI

/// Small: label, the word in Playfair Black, then "isim · meaning" cut at
/// three lines.
struct WordOfTheDaySmallView: View {
    let word: DailyWord

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            WidgetLabel()
            Text(word.word)
                .font(.lugat(.displayBlack, 34, relativeTo: .title))
                .foregroundStyle(Color.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.top, 2)
            WidgetDefinition(word: word, size: 13)
                .lineLimit(3)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
