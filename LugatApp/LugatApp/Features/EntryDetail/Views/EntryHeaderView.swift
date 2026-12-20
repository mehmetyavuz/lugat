import SwiftUI

/// The header for one entry: the headword set large in Playfair Black, its
/// homograph numeral, pronunciation, origin, and proper/plural tags.
struct EntryHeaderView: View {
    let entry: Entry
    /// 1-based position when the headword has multiple homographs; nil for a
    /// sole entry (no Roman numeral shown).
    let homographNumber: Int?

    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(entry.word)
                    // The iPad's wider page takes a larger headword.
                    .font(sizeClass == .regular ? .lugat(.displayBlack, 84, relativeTo: .largeTitle) : .headword)
                    .foregroundStyle(Color.ink)
                    .lineLimit(3)
                    .minimumScaleFactor(0.45)
                if let homographNumber, let numeral = Self.romanNumeral(homographNumber) {
                    Text(numeral)
                        .font(.lugat(.displayBold, 26, relativeTo: .title2))
                        .foregroundStyle(Color.cherry)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            if let pronunciation = entry.pronunciation, !pronunciation.isEmpty {
                Text(pronunciation)
                    .font(.lugat(.textItalic, 16, relativeTo: .callout))
                    .foregroundStyle(Color.lead)
            }

            if let origin = entry.displayLanguage {
                originLine(origin)
            }

            if entry.isProperNoun || entry.isPlural {
                HStack(spacing: 6) {
                    if entry.isProperNoun { TagChip("özel", accessibilityText: "özel isim") }
                    if entry.isPlural { TagChip("çoğul") }
                }
                .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// "KÖKEN  Arapça kitāb": the language upright, the source form in italics.
    private func originLine(_ origin: String) -> some View {
        let parts = origin.split(separator: " ", maxSplits: 1).map(String.init)
        let language = Text(parts[0]).font(.lugat(.text, 16, relativeTo: .callout))
        let source = parts.count > 1
            ? Text(" \(parts[1])").font(.lugat(.textItalic, 16, relativeTo: .callout))
            : Text("")
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("KÖKEN").smallCapsLabel()
            Text("\(language)\(source)")
                .foregroundStyle(Color.lead)
        }
        .accessibilityElement(children: .combine)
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
