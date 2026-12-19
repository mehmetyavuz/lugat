import SwiftUI

/// "isim · Sevgi, istek…": the property in italics, then the first meaning.
struct WidgetDefinition: View {
    let word: DailyWord
    var size: CGFloat = 13

    var body: some View {
        let meaning = Text(word.meaning ?? "").font(.lugat(.text, size, relativeTo: .footnote))
        Group {
            if let property = word.property {
                let tag = Text(property).font(.lugat(.textItalic, size, relativeTo: .footnote))
                Text("\(tag) · \(meaning)")
            } else {
                meaning
            }
        }
        .foregroundStyle(Color.ink)
        .lineSpacing(1)
    }
}
