import SwiftUI

/// One homograph's full content: header, numbered meanings, compound words,
/// and proverbs.
struct EntrySectionView: View {
    let entry: EntryDetail
    let homographNumber: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
            EntryHeaderView(entry: entry.entry, homographNumber: homographNumber)

            meanings
                .padding(.top, 18)
                .overlay(alignment: .top) { HairlineRule() }

            if let compounds = compoundWords {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    OrnamentDivider()
                        .padding(.bottom, DesignTokens.Spacing.sm)
                    Text("BİRLEŞİK KELİMELER")
                        .smallCapsLabel(.ink)
                        .accessibilityAddTraits(.isHeader)
                    FlowLayout {
                        ForEach(compounds, id: \.self) { word in
                            NavigationLink(value: word) {
                                WordChip(word: word)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            if !entry.proverbs.isEmpty {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    SectionHead(title: "Atasözleri ve Deyimler")
                    ForEach(entry.proverbs) { proverb in
                        NavigationLink(value: proverb) {
                            HStack(spacing: DesignTokens.Spacing.md) {
                                Text(proverb.text)
                                    .font(.lugat(.text, 17))
                                    .foregroundStyle(Color.ink)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: DesignTokens.Spacing.sm)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Color.lead)
                                    .accessibilityHidden(true)
                            }
                            .padding(.vertical, DesignTokens.Spacing.sm)
                            .frame(minHeight: 50)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.row)
                        .leaderBelow()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var meanings: some View {
        if entry.meanings.isEmpty {
            Text("Bu kayıt için anlam bulunmuyor.")
                .font(.lugat(.textItalic, 17))
                .foregroundStyle(Color.lead)
        } else {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(Array(entry.meanings.enumerated()), id: \.element.meaning.id) { index, meaning in
                    MeaningView(number: index + 1, meaning: meaning)
                }
            }
        }
    }

    /// Non-empty, trimmed compound words, or nil when the entry has none.
    private var compoundWords: [String]? {
        guard let raw = entry.entry.compounds, !raw.isEmpty else { return nil }
        let words = raw
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        return words.isEmpty ? nil : words
    }
}

extension Proverb: Identifiable {}
