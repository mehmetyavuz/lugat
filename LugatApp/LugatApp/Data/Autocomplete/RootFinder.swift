import Foundation

/// Finds the dictionary headword an inflected Turkish word comes from:
/// "kitaplarımızdan" → "kitap", "gidiyorum" → "gitmek", "renginden" → "renk".
///
/// Turkish piles suffixes onto a root, so people often look up forms that are
/// neither headwords nor prefixes of one. This takes the longest beginning of
/// the word that is a headword (as is, or as a verb with -mak/-mek) **and**
/// whose remainder splits entirely into known suffixes, undoing the sound
/// changes a suffix causes on the way: hardening (ağac-ı → ağaç), dropped
/// vowels (burn-u → burun), doubled consonants (hakk-ı → hak) and narrowing
/// before -yor (anlı-yor → anla). Only real headwords come back.
///
/// The system lemmatizer (`NLTagger` `.lemma`) knows Turkish, but on iOS its
/// model is an on-demand download: it's missing on many devices and the app
/// makes no network use. This works the same everywhere, with nothing to fetch.
struct RootFinder: Sendable {
    let index: AutocompleteIndex

    /// The headwords `word` is an inflection of, best first (at most one
    /// today). Empty when `word` is itself a headword, has a space in it, or
    /// isn't recognized.
    func roots(of word: String) -> [String] {
        let word = TurkishText.lower(word.trimmingCharacters(in: .whitespacesAndNewlines))
        guard word.count >= 3, !word.contains(" "), index.headword(matching: word) == nil else { return [] }

        // A proper noun's suffixes follow an apostrophe: "İstanbul'dan".
        if let apostrophe = word.firstIndex(where: { $0 == "'" || $0 == "’" }) {
            let stem = String(word[..<apostrophe])
            return index.headword(matching: stem).map { [$0] } ?? []
        }
        return longestRoot(of: word).map { [$0] } ?? []
    }

    // MARK: - Analysis

    private func longestRoot(of word: String) -> String? {
        let letters = Array(word)
        for length in stride(from: letters.count, through: 2, by: -1) {
            let stem = String(letters[..<length])
            let rest = String(letters[length...])
            for (candidate, kind) in Self.candidates(stem: stem, rest: rest) where Suffixes.cover(rest, after: kind) {
                if let root = index.headword(matching: candidate), TurkishText.fold(root) != TurkishText.fold(word) {
                    return root
                }
            }
        }
        return nil
    }

    /// Possible dictionary forms of `stem`, most likely first, each with the
    /// kind of root it would be. Each spelling is tried as a verb before as
    /// is: a long verb form ("düşündüklerimizi") should find "düşünmek", not
    /// the old noun "düşün".
    static func candidates(stem: String, rest: String) -> [(String, Suffixes.State)] {
        var stems = [stem]
        var verbOnly: [String] = []
        var nounOnly: [String] = []
        let startsWithVowel = rest.first.map(isVowel) ?? false

        // Hardening: a noun's final b/c/d/g/ğ before a vowel was p/ç/t/k/k
        // ("kitab-ı"). Verbs only soften t → d, and only short ones ("gid-iyor",
        // "ed-er"); "koşturd-ular" is "koştur-dular", not "koşturt-".
        if startsWithVowel || rest.isEmpty, let last = stem.last, let hard = hardened[last] {
            let hardStem = String(stem.dropLast()) + String(hard)
            if last == "d", stem.count <= 4 {
                stems.append(hardStem)
            } else {
                nounOnly.append(hardStem)
            }
        }
        // Narrowing: a verb's a/e became ı/i/u/ü before -yor ("anlıyor", "diyor").
        if rest.hasPrefix("yor"), let last = stem.last, let wide = widened[last] {
            verbOnly.append(String(stem.dropLast()) + String(wide))
        }
        if startsWithVowel, stem.count >= 3 {
            let chars = Array(stem)
            let (a, b) = (chars[chars.count - 2], chars[chars.count - 1])
            // Doubling: "hakk-ı" → "hak", "hiss-i" → "his".
            if a == b, !isVowel(b) {
                stems.append(String(chars.dropLast()))
            }
            // Dropped vowel: "burn-u" → "burun", "oğl-u" → "oğul", "isim".
            if !isVowel(a), !isVowel(b) {
                let head = String(chars.dropLast())
                stems += ["ı", "i", "u", "ü"].map { head + $0 + String(b) }
            }
        }
        return stems.flatMap { [($0 + infinitive(after: $0), .verb), ($0, .noun)] }
            + nounOnly.map { ($0, .noun) }
            + verbOnly.map { ($0 + infinitive(after: $0), .verb) }
    }

    /// "mak" after a back vowel, "mek" after a front one (vowel harmony).
    static func infinitive(after stem: String) -> String {
        let lastVowel = stem.last(where: isVowel)
        return lastVowel.map { "eiöüî".contains($0) } == true ? "mek" : "mak"
    }

    private static func isVowel(_ c: Character) -> Bool { "aıoueiöüâîû".contains(c) }

    private static let hardened: [Character: Character] = ["b": "p", "c": "ç", "d": "t", "g": "k", "ğ": "k"]
    private static let widened: [Character: Character] = ["ı": "a", "u": "a", "i": "e", "ü": "e"]
}

/// Turkish suffixes and the order they come in, as a small state machine: a
/// noun takes plural → possessive → case → copula and person; a verb takes
/// voice → negation → tense → person, or becomes a noun through a participle.
/// A word's remainder after its root must be a path through it, so "-yor"
/// never follows a noun ("bakı-yor") and person never follows a bare verb
/// stem ("söylet-im").
enum Suffixes {
    enum State: Hashable, Sendable {
        case noun, plural, possessed, cased
        case verb
        /// After a tense or the copula: person endings, more tense/copula.
        case finite
        /// Nothing but a question particle may follow.
        case end
    }

    /// True when `rest` can follow a root of the given kind (empty always can).
    static func cover(_ rest: String, after root: State) -> Bool {
        let letters = Array(rest)
        var reachable = [Set<State>](repeating: [], count: letters.count + 1)
        reachable[0] = [root]
        for start in 0..<letters.count where !reachable[start].isEmpty {
            for length in 1...min(maxLength, letters.count - start) {
                guard let moves = table[String(letters[start..<start + length])] else { continue }
                for move in moves where !reachable[start].isDisjoint(with: move.from) {
                    reachable[start + length].insert(move.to)
                }
            }
        }
        return !reachable[letters.count].isEmpty
    }

    private struct Move: Sendable {
        let from: Set<State>
        let to: State
    }

    private static let nominal: Set<State> = [.noun, .plural, .possessed, .cased]

    /// (patterns, from, to). Capitals are harmony slots, see `expand`.
    private static let rules: [([String], Set<State>, State)] = [
        // Nouns.
        (["lAr"], [.noun], .plural),
        (["m", "Im", "n", "In", "I", "sI", "mIz", "ImIz", "nIz", "InIz"], [.noun, .plural], .possessed),
        (["lArI"], [.noun], .possessed),
        (["yI", "nI", "I", "yA", "nA", "A", "DA", "nDA", "DAn", "nDAn", "nIn", "In", "ylA", "lA", "CA", "nCA"],
         [.noun, .plural, .possessed], .cased),
        (["ki"], [.noun, .cased], .noun),
        (["lI", "sIz", "lIK", "CI", "CIK"], [.noun], .noun),
        (["lA", "lAş", "lAn"], [.noun], .verb),
        // The copula on nouns: "güzeldi", "evdeyim", "öğretmensiniz".
        (["DI", "yDI", "mIş", "ymIş", "sA", "ysA", "DIr"], nominal, .finite),
        (["yIm", "Im", "sIn", "yIz", "Iz", "sInIz", "ken", "yken"], nominal, .end),
        // Verbs: voice, negation, ability.
        (["Il", "In", "Iş", "DIr", "It", "t", "Ar", "Ir"], [.verb], .verb),
        (["mA", "mI", "yAbil", "Abil", "yAmA", "AmA", "yAmI", "AmI"], [.verb], .verb),
        // Tenses and moods.
        (["yor", "Iyor", "yAcAK", "AcAK", "Ar", "Ir", "r", "mAz", "mAlI", "DI", "mIş", "sA", "yA", "A"],
         [.verb], .finite),
        // Participles and verbal nouns, which inflect like nouns.
        (["mA", "mAK", "yIş", "Iş", "yAn", "An", "DIK", "yAcAK", "AcAK", "mAz"], [.verb], .noun),
        // Converbs and imperatives.
        (["yArAk", "ArAk", "yIp", "Ip", "yIncA", "IncA", "mAdAn", "yAlI", "AlI", "DIkçA", "In", "InIz", "sIn", "sInlAr"],
         [.verb], .end),
        // After a tense: more tense or copula, then person.
        (["DI", "mIş", "sA", "ydI", "ymIş", "ysA", "lAr"], [.finite], .finite),
        (["m", "n", "k", "Im", "yIm", "sIn", "Iz", "yIz", "sInIz", "nIz", "lAr", "DIr", "ken"], [.finite], .end),
        // Question particle (written apart, but typed together often enough).
        (["mI"], nominal.union([.finite, .end]), .end),
    ]

    private static let table: [String: [Move]] = {
        var table: [String: [Move]] = [:]
        for (patterns, from, to) in rules {
            for form in patterns.flatMap(expand) {
                table[form, default: []].append(Move(from: from, to: to))
            }
        }
        return table
    }()

    private static let maxLength = table.keys.map(\.count).max() ?? 1

    /// Writes a pattern in its harmony forms: "A" → a/e, "I" → ı/i/u/ü,
    /// "D" → d/t, "C" → c/ç, "K" → k/ğ.
    private static func expand(_ pattern: String) -> [String] {
        var forms = [""]
        for c in pattern {
            let options: [Character] = switch c {
            case "A": ["a", "e"]
            case "I": ["ı", "i", "u", "ü"]
            case "D": ["d", "t"]
            case "C": ["c", "ç"]
            case "K": ["k", "ğ"]
            default: [c]
            }
            forms = forms.flatMap { form in options.map { form + String($0) } }
        }
        return forms
    }
}
