import SwiftUI

/// The header for one entry: headword, homograph numeral, pronunciation, and
/// origin language.
struct EntryHeaderView: View {
    let entry: Entry
    /// 1-based position when the headword has multiple homographs; nil for a
    /// sole entry (no Roman numeral shown).
    let homographNumber: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(entry.word)
                    .font(.headword())
                if let homographNumber, let numeral = Self.romanNumeral(homographNumber) {
                    Text(numeral)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            if let pronunciation = entry.pronunciation, !pronunciation.isEmpty {
                Text(pronunciation)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                if let origin = entry.displayLanguage {
                    Text(origin)
                        .font(.subheadline)
                        .italic()
                        .foregroundStyle(.secondary)
                }
                if entry.isProperNoun {
                    TagChip("özel")
                }
                if entry.isPlural {
                    TagChip("çoğul")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    static func romanNumeral(_ value: Int) -> String? {
        let table: [(Int, String)] = [(10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I")]
        guard value > 0, value < 40 else { return nil }
        var remainder = value
        var result = ""
        for (number, symbol) in table {
            while remainder >= number {
                result += symbol
                remainder -= number
            }
        }
        return result
    }
}
