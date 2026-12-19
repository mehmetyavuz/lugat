import SwiftUI

/// "Günün Kelimesi": a sheet of lighter paper under a double rule, with the
/// word, its first meaning, and an example with its author.
struct WordOfTheDayCard: View {
    let word: DailyWord
    var date: Date = .now

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            HStack {
                Text("GÜNÜN KELİMESİ").smallCapsLabel(.cherry)
                Spacer()
                Text(TurkishText.upper(date.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "tr_TR")))))
                    .smallCapsLabel()
            }

            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(word.word)
                    .font(.featureWord)
                    .foregroundStyle(Color.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                if let property = word.property {
                    Text(property)
                        .font(.lugat(.textItalic, 15, relativeTo: .subheadline))
                        .foregroundStyle(Color.lead)
                }
            }

            if let meaning = word.meaning, !meaning.isEmpty {
                Text("\(Text("1. ").font(.lugat(.textSemibold, 17)))\(Text(meaning).font(.lugat(.text, 17)))")
                    .foregroundStyle(Color.ink)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let example = word.example {
                ExampleQuote(text: example, author: word.exampleAuthor, size: 15)
                    .lineLimit(3)
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.lg)
        .padding(.top, DesignTokens.Spacing.lg)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.page)
        .overlay(alignment: .top) { DoubleRule() }
        .overlay(alignment: .bottom) { HairlineRule(color: .rule) }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    WordOfTheDayCard(word: DailyWord(
        id: 1, word: "gönül",
        meaning: "Sevgi, istek, düşünüş, anma, hatır vb. kalpte oluşan duyguların kaynağı",
        property: "isim",
        example: "Gönüllerin birbirine kaynaştığı o günler millî bayramlarımızdan biriydi.",
        exampleAuthor: "Orhan Seyfi Orhon"
    ))
    .padding()
    .screenCanvas()
}
