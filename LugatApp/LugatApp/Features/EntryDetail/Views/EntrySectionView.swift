import SwiftUI

/// One homograph's full content: header, meanings, compounds, and proverbs.
struct EntrySectionView: View {
    let entry: EntryDetail
    let homographNumber: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            EntryHeaderView(entry: entry.entry, homographNumber: homographNumber)

            if entry.meanings.isEmpty {
                Text("Bu kayıt için anlam bulunmuyor.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(Array(entry.meanings.enumerated()), id: \.element.meaning.id) { index, meaning in
                        MeaningView(number: index + 1, meaning: meaning)
                    }
                }
            }

            if let compounds = compoundWords {
                sectionDivider("Birleşik Kelimeler")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(compounds, id: \.self) { word in
                            NavigationLink(value: word) {
                                TagChip(word)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            if !entry.proverbs.isEmpty {
                sectionDivider("Atasözleri ve Deyimler")
                VStack(spacing: 0) {
                    ForEach(entry.proverbs) { proverb in
                        NavigationLink(value: proverb) {
                            HStack {
                                Text(proverb.text)
                                    .font(.callout)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 8)
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                                    .accessibilityHidden(true)
                            }
                            .contentShape(.rect)
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }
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

    private func sectionDivider(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.top, 4)
    }
}

extension Proverb: Identifiable {}
