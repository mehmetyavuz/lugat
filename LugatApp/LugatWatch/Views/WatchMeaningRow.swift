import SwiftUI

/// A numbered meaning: cherry figure in the margin, "isim · definition",
/// then the first example and its author.
struct WatchMeaningRow: View {
    let number: Int
    let meaning: MeaningDetail

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("\(number)")
                .font(.watchSerif(17, weight: .textSemibold, relativeTo: .headline))
                .foregroundStyle(WatchPalette.cherry)
                .frame(minWidth: 14, alignment: .leading)
                .accessibilityLabel("\(number).")

            VStack(alignment: .leading, spacing: 4) {
                definition
                if let example = firstExample, let text = example.example.text {
                    Text("“\(text)”")
                        .font(.watchSerif(13, weight: .textItalic, relativeTo: .footnote))
                        .foregroundStyle(WatchPalette.exampleInk)
                    if let author = example.author?.fullName {
                        Text(TurkishText.upper(author))
                            .font(.watchSerif(9, weight: .textSemibold, relativeTo: .caption2))
                            .tracking(1.2)
                            .foregroundStyle(WatchPalette.lead)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var definition: Text {
        let text = Text(meaning.meaning.text).font(.watchSerif(15, relativeTo: .body))
        guard let property = meaning.properties.first?.fullName else {
            return text.foregroundStyle(WatchPalette.ink)
        }
        let tag = Text(property)
            .font(.watchSerif(14, weight: .textItalic, relativeTo: .body))
            .foregroundStyle(WatchPalette.lead)
        return Text("\(tag) \(text.foregroundStyle(WatchPalette.ink))")
    }

    private var firstExample: ExampleDetail? {
        meaning.examples.first { !($0.example.text ?? "").isEmpty }
    }
}
