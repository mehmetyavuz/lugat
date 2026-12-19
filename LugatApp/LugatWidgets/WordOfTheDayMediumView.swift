import SwiftUI

/// Medium: the small layout on the left; on the right, behind a column rule,
/// the example sentence and its author.
struct WordOfTheDayMediumView: View {
    let word: DailyWord

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                WidgetLabel()
                Text(word.word)
                    .font(.lugat(.displayBlack, 30, relativeTo: .title))
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.top, 2)
                WidgetDefinition(word: word, size: 12.5)
                    .lineLimit(4)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            if let example = word.example {
                VStack(alignment: .leading, spacing: 6) {
                    Text("“\(example)”")
                        .font(.lugat(.textItalic, 12, relativeTo: .caption))
                        .foregroundStyle(Color.exampleInk)
                        .lineLimit(6)
                    Spacer(minLength: 0)
                    if let author = word.exampleAuthor {
                        Text(TurkishText.upper(author))
                            .font(.lugat(.textSemibold, 9.5, relativeTo: .caption2))
                            .tracking(1.4)
                            .foregroundStyle(Color.lead)
                            .lineLimit(2)
                    }
                }
                .frame(width: 124, alignment: .leading)
                .frame(maxHeight: .infinity, alignment: .topLeading)
                .padding(.leading, 12)
                .overlay(alignment: .leading) {
                    Rectangle().fill(Color.ink).frame(width: 1)
                }
            }
        }
    }
}
