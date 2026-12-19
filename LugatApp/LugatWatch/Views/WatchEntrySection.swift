import SwiftUI

/// One homograph: headword, origin line, and its meanings.
struct WatchEntrySection: View {
    let detail: EntryDetail

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(detail.entry.word)
                .font(.watchSerif(26, weight: .textSemibold, relativeTo: .title2))
                .foregroundStyle(WatchPalette.ink)
                .lineLimit(3)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)

            if let origin = detail.entry.displayLanguage {
                Text(origin)
                    .font(.watchSerif(13, weight: .textItalic, relativeTo: .footnote))
                    .foregroundStyle(WatchPalette.lead)
            }

            DoubleRule(color: WatchPalette.ink.opacity(0.6))

            ForEach(Array(detail.meanings.enumerated()), id: \.element.meaning.id) { index, meaning in
                WatchMeaningRow(number: index + 1, meaning: meaning)
            }
        }
    }
}
