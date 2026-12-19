import SwiftUI

/// An example sentence in italics behind a hairline, followed by its author in
/// tracked small capitals — the way printed dictionaries cite their sources.
struct ExampleQuote: View {
    let text: String
    let author: String?
    var size: CGFloat = 16

    var body: some View {
        quote
            .foregroundStyle(Color.exampleInk)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.leading, DesignTokens.Spacing.md)
            .overlay(alignment: .leading) {
                Rectangle().fill(Color.ink).frame(width: 1).accessibilityHidden(true)
            }
    }

    private var quote: Text {
        let sentence = Text("“\(text)”").font(.lugat(.textItalic, size, relativeTo: .callout))
        guard let author, !author.isEmpty else { return sentence }
        let credit = Text("\u{00A0}\u{00A0}—\u{00A0}\(TurkishText.upper(author))")
            .font(.label)
            .tracking(1.3)
            .foregroundStyle(Color.lead)
        return Text("\(sentence)\(credit)")
    }
}
