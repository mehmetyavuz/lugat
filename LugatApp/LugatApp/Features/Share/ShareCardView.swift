import SwiftUI

/// The shareable card: a printed dictionary page on a paper mat, 360×450 pt
/// (4:5), rendered at 3× to 1080×1350 by `ShareCardRenderer`. Always light
/// paper. The body shows as many meanings as fit: three, two, or one with
/// or without an example, then "+N ANLAM DAHA".
struct ShareCardView: View {
    let card: ShareCard

    static let size = CGSize(width: 360, height: 450)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            runningHead
            heading
                .padding(.top, 14)
            if let meta = card.meta {
                Text(meta)
                    .font(.lugat(.textItalic, 13))
                    .foregroundStyle(Color.lead)
                    .lineLimit(1)
                    .padding(.top, 2)
            }
            if card.kind == .proverb {
                OrnamentDivider().padding(.vertical, 14)
            } else {
                HairlineRule(color: .rule).padding(.vertical, 12)
            }
            // The first variant that fits wins: an example outranks a third
            // meaning, but never leaves a meaning out for no example.
            ViewThatFits(in: .vertical) {
                senses(shown: 3, lineLimit: 3, exampleLines: 3)
                if card.example(within: 2) != nil {
                    senses(shown: 2, lineLimit: 3, exampleLines: 3)
                }
                senses(shown: 3, lineLimit: 3, exampleLines: 0)
                senses(shown: 2, lineLimit: 3, exampleLines: 0)
                senses(shown: 1, lineLimit: 5, exampleLines: 3)
                senses(shown: 1, lineLimit: 8, exampleLines: 0)
                senses(shown: 1, lineLimit: 4, exampleLines: 0)
            }
            // All the free height goes to the variants; a Spacer beside them
            // would take half of it and make long meanings fall back early.
            .frame(maxHeight: .infinity, alignment: .topLeading)
            .padding(.bottom, 12)
            footer
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.page)
        .overlay(RoundedRectangle(cornerRadius: 2).strokeBorder(Color.rule, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 2))
        .padding(14)
        .frame(width: Self.size.width, height: Self.size.height)
        .background(Color.canvas)
        .environment(\.colorScheme, .light)
        .dynamicTypeSize(.large)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(card.accessibilityDescription)
    }

    private var runningHead: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(card.kind == .proverb ? "ATASÖZÜ VE DEYİM" : "TÜRKÇE SÖZLÜK")
                .font(.lugat(.textSemibold, 10))
                .tracking(1.6)
                .foregroundStyle(Color.cherry)
            DoubleRule()
        }
    }

    @ViewBuilder
    private var heading: some View {
        switch card.kind {
        case .entry:
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(card.title)
                    .font(.lugat(.displayBlack, 52))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                if let numeral = card.homographNumeral {
                    Text(numeral)
                        .font(.lugat(.displayBold, 20))
                        .foregroundStyle(Color.cherry)
                }
            }
            .foregroundStyle(Color.ink)
        case .proverb:
            Text(card.title)
                .font(.lugat(.displayBold, 30))
                .foregroundStyle(Color.ink)
                .lineLimit(4)
                .minimumScaleFactor(0.6)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The first `shown` meanings, an example under its own meaning when
    /// `exampleLines` > 0, and the count of what was left out.
    private func senses(shown: Int, lineLimit: Int, exampleLines: Int) -> some View {
        let example = exampleLines > 0 ? card.example(within: shown) : nil
        let remaining = card.remaining(afterShowing: shown)
        // A lone meaning gets the room: 5 lines beside an example, else 8.
        let lineLimit = min(shown, card.senses.count) == 1 ? max(lineLimit, example == nil ? 8 : 5) : lineLimit
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(card.senses.prefix(shown).enumerated()), id: \.offset) { index, sense in
                VStack(alignment: .leading, spacing: 8) {
                    senseLine(sense, showsTags: index > 0 || card.kind == .proverb, lineLimit: lineLimit)
                    if let example, example.index == index {
                        ExampleQuote(text: example.example.text, author: example.example.author, size: 13.5)
                            .lineLimit(exampleLines)
                            .padding(.leading, card.senses.count > 1 ? 24 : 0)
                    }
                }
            }
            if remaining > 0 {
                Text("+\(remaining) ANLAM DAHA")
                    .font(.lugat(.textSemibold, 10))
                    .tracking(1.4)
                    .foregroundStyle(Color.lead)
                    .padding(.leading, card.senses.count > 1 ? 24 : 0)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func senseLine(_ sense: ShareCard.Sense, showsTags: Bool, lineLimit: Int) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            if card.senses.count > 1 {
                Text("\(sense.number)")
                    .font(.lugat(.displayBlack, 20))
                    .foregroundStyle(Color.cherry)
                    .frame(width: 24, alignment: .leading)
            }
            definition(sense, showsTags: showsTags)
                .lineLimit(lineLimit)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The definition, after its tags in italics ("mecaz" in the accent).
    private func definition(_ sense: ShareCard.Sense, showsTags: Bool) -> Text {
        var text = Text("")
        if showsTags {
            for tag in sense.tags {
                let label = Text("\(tag.text) ")
                    .font(.lugat(.textItalic, 15))
                    .foregroundStyle(tag.isFigurative ? Color.cherry : Color.lead)
                text = Text("\(text)\(label)")
            }
        }
        let body = Text(sense.text).font(.lugat(.text, 15)).foregroundStyle(Color.ink)
        return Text("\(text)\(body)")
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            DottedRule()
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Lügat")
                    .font(.lugat(.displayBlack, 20))
                    .foregroundStyle(Color.ink)
                Rectangle()
                    .fill(Color.cherry)
                    .frame(width: 5, height: 5)
                    .rotationEffect(.degrees(45))
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }
                Text("TÜRKÇE SÖZLÜK")
                    .font(.lugat(.textSemibold, 9))
                    .tracking(1.6)
                    .foregroundStyle(Color.lead)
            }
        }
    }
}

#Preview("Entry") {
    ShareCardView(card: .preview)
}

#Preview("Proverb") {
    ShareCardView(card: ShareCard(
        kind: .proverb, title: "Gönül ferman dinlemez", homographNumeral: nil, meta: nil,
        senses: [.init(number: 1, tags: [], text: "Sevgi, istek gibi duygular zorla yönlendirilemez.", example: nil)],
        otherMeanings: 0
    ))
}

extension ShareCard {
    static let preview = ShareCard(
        kind: .entry, title: "gönül", homographNumeral: nil, meta: "isim · Farsça gönül",
        senses: [
            .init(number: 1, tags: [.init(text: "isim", isFigurative: false)],
                  text: "Sevgi, istek, düşünüş, anma, hatır vb. kalpte oluşan duyguların kaynağı",
                  example: .init(text: "Gönlü olmayınca hiçbir iş yürümez.", author: nil)),
            .init(number: 2, tags: [.init(text: "mecaz", isFigurative: true)],
                  text: "Bir şeyi yapmayı isteme, istek", example: nil),
            .init(number: 3, tags: [], text: "Alçak gönüllülük, tevazu", example: nil),
            .init(number: 4, tags: [], text: "Sevgi, aşk", example: nil),
        ],
        otherMeanings: 0
    )
}
