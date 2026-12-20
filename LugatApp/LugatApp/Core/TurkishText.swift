import Foundation

/// Turkish-aware text folding for search.
enum TurkishText {
    private static let turkish = Locale(identifier: "tr_TR")

    /// The search key for a word: Turkish-locale lowercasing (so `İ`→`i` and
    /// `I`→`ı` fold correctly, unlike the old app's locale-independent
    /// `lowercased()`), then circumflex vowels collapse to their base letter
    /// (`â`→`a`, `î`→`i`, `û`→`u`). The circumflex fold makes queries typed
    /// without the diacritic (`aciz`) match the accented headword (`âciz`),
    /// which is exactly what the old `autocompleteSapka.json` map encoded — so
    /// that file is unnecessary. Other Turkish letters (ı ö ş ü ç ğ) are left
    /// intact: they are easy to type on a Turkish keyboard and folding them
    /// would blur distinct words.
    /// Turkish-locale uppercasing for display labels: `i`→`İ`, `ı`→`I`.
    static func upper(_ text: String) -> String {
        text.uppercased(with: turkish)
    }

    /// Turkish-locale lowercasing: `İ`→`i`, `I`→`ı`.
    static func lower(_ text: String) -> String {
        text.lowercased(with: turkish)
    }

    static func fold(_ text: String) -> String {
        var result = text.lowercased(with: turkish)
        if result.contains(where: \.isCircumflexVowel) {
            result = String(result.map { $0.circumflexBase ?? $0 })
        }
        return result
    }
}

private extension Character {
    var isCircumflexVowel: Bool { circumflexBase != nil }

    var circumflexBase: Character? {
        switch self {
        case "â": return "a"
        case "î": return "i"
        case "û": return "u"
        default: return nil
        }
    }
}
