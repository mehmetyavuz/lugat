import SwiftUI

/// A headword found from a description: the headword, then the definition
/// that matched in lead with the shared words in semibold ink, and a quiet
/// "3/4" (shared / description words) where suggestions show their number.
struct ReverseRow: View {
    let hit: DefinitionHit
    let open: (String) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button { open(hit.headword) } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(hit.headword)
                        .font(.lugat(.displayMedium, 22, relativeTo: .title3))
                        .foregroundStyle(Color.ink)
                    Spacer(minLength: DesignTokens.Spacing.sm)
                    if !dynamicTypeSize.isAccessibilitySize { strength }
                }
                definition
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? 6 : 3)
                    .multilineTextAlignment(.leading)
                if dynamicTypeSize.isAccessibilitySize { strength }
            }
            .padding(.top, DesignTokens.Spacing.md)
            .padding(.bottom, DesignTokens.Spacing.sm)
            .frame(minHeight: 50, alignment: .bottom)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.row)
        .leaderBelow()
        .selectionMark(for: hit.headword)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(hit.headword). \(hit.senseNumber > 1 ? "\(hit.senseNumber). anlam: " : "")\(hit.definition)"
        )
        .accessibilityValue("\(hit.termCount) kelimeden \(hit.matchedTerms) tanesi eşleşti.")
        .accessibilityHint("Maddeyi açar.")
        .accessibilityAddTraits(.isButton)
    }

    private var strength: some View {
        Text("\(hit.matchedTerms)/\(hit.termCount)")
            .font(.lugat(.text, 13, relativeTo: .footnote))
            .foregroundStyle(Color.lead)
            .accessibilityHidden(true)
    }

    private var definition: Text {
        var text = Text("")
        if hit.senseNumber > 1 {
            text = Text("\(hit.senseNumber). ").foregroundStyle(Color.lead)
        }
        for segment in Self.visibleSegments(of: hit.segments) {
            let run = Text(segment.text)
                .font(.lugat(segment.isMatch ? .textSemibold : .text, 15, relativeTo: .subheadline))
                .foregroundStyle(segment.isMatch ? Color.ink : Color.lead)
            text = Text("\(text)\(run)")
        }
        return text.font(.lugat(.text, 15, relativeTo: .subheadline))
    }

    /// When the first shared word sits deep in a long definition (past ~90
    /// characters), start ~30 characters before it, at a word, after "… ".
    nonisolated static func visibleSegments(of segments: [DefinitionHit.Segment]) -> [DefinitionHit.Segment] {
        var offset = 0
        var firstMatch: Int?
        var starts: [Int] = []
        for segment in segments {
            starts.append(offset)
            if segment.isMatch, firstMatch == nil { firstMatch = offset }
            offset += segment.text.count
        }
        guard let firstMatch, firstMatch > 90 else { return segments }
        let target = firstMatch - 30
        // The first word that starts at or after the target.
        guard let index = segments.indices.first(where: { starts[$0] >= target && $0 > 0 && segments[$0].text.first?.isLetter == true })
        else { return segments }
        return [.init(text: "… ", isMatch: false)] + segments[index...]
    }
}

#Preview {
    VStack(spacing: 0) {
        ReverseRow(hit: DefinitionHit(
            headword: "gönül", entryId: 1, senseNumber: 1,
            definition: "Sevgi, istek, düşünüş, anma, hatır vb. kalpte oluşan duyguların kaynağı",
            segments: [
                .init(text: "Sevgi, istek, düşünüş, anma, hatır vb. ", isMatch: false),
                .init(text: "kalpte", isMatch: true), .init(text: " ", isMatch: false),
                .init(text: "oluşan", isMatch: true), .init(text: " ", isMatch: false),
                .init(text: "duyguların", isMatch: true), .init(text: " ", isMatch: false),
                .init(text: "kaynağı", isMatch: true),
            ],
            matchedTerms: 4, termCount: 4, score: 20
        )) { _ in }
    }
    .padding()
    .screenCanvas()
}
