import Foundation

/// Turns definition text, or a description the user types, into the search
/// terms of the definitions index: each word Turkish-folded and reduced to
/// the headword it inflects ("duyguların" → "duygu", "kaynağı" → "kaynak",
/// "oluşan" → "oluşmak"), very common function words dropped.
///
/// The index (`definitions.sqlite3`) is built with this same code by
/// `Tools/build-definitions-index.sh`, so a description matches a definition
/// whatever suffixes either uses.
struct DefinitionTerms: Sendable {
    let finder: RootFinder

    func terms(in text: String) -> [String] {
        Self.words(in: text).compactMap { word in
            let folded = TurkishText.fold(word)
            guard folded.count >= 2, !Self.stopWords.contains(folded) else { return nil }
            let term = verb(for: finder.roots(of: word).first.map(TurkishText.fold) ?? folded)
            return Self.stopWords.contains(term) ? nil : term
        }
    }

    /// A verbal noun that is its own headword ("koruma", from "korumaya")
    /// stands for its verb ("korumak", from "koruyan"), so both spellings of
    /// the same idea match.
    private func verb(for term: String) -> String {
        guard term.hasSuffix("ma") || term.hasSuffix("me") else { return term }
        let verb = term + "k"
        return finder.index.headword(matching: verb) != nil ? verb : term
    }

    /// The letter runs of `text`: "Bir şeyi, -den" → ["Bir", "şeyi", "den"].
    static func words(in text: String) -> [String] {
        text.split { !$0.isLetter }.map(String.init)
    }

    /// Words so common in definitions that they say nothing about a meaning.
    static let stopWords: Set<String> = [
        "ve", "veya", "yahut", "ya", "ile", "bir", "bu", "şu", "o", "da", "de", "ki",
        "için", "gibi", "olan", "olarak", "olmak", "etmek", "en", "daha", "çok",
        "her", "ise", "kadar", "göre", "vb", "bk", "mi", "mı", "mu", "mü",
        "ne", "ama", "fakat", "hem", "çok", "az", "pek", "kendi", "biri", "şey",
    ]
}
