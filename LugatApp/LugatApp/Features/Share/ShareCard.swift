import Foundation

/// What a shared card shows: a headword (or proverb), a meta line, the
/// meanings in order and the first example among them. The view decides how
/// many meanings fit; `remaining(afterShowing:)` counts the rest.
struct ShareCard: Hashable, Sendable {
    enum Kind: Hashable, Sendable { case entry, proverb }

    struct Tag: Hashable, Sendable {
        let text: String
        let isFigurative: Bool
    }

    struct Example: Hashable, Sendable {
        let text: String
        let author: String?
    }

    struct Sense: Hashable, Sendable {
        let number: Int
        let tags: [Tag]
        let text: String
        let example: Example?
    }

    let kind: Kind
    let title: String
    /// "I" when the headword has homographs; the card shows the first one.
    let homographNumeral: String?
    /// "isim · Arapça kitāb": pronunciation, the first meaning's tags, origin.
    let meta: String?
    let senses: [Sense]
    /// Meanings not on the card at all: those of the other homographs.
    let otherMeanings: Int

    /// Meanings left out when the card shows `shown` of them.
    func remaining(afterShowing shown: Int) -> Int {
        max(senses.count - shown, 0) + otherMeanings
    }

    /// The first example among the first `shown` senses: (sense index, example).
    func example(within shown: Int) -> (index: Int, example: Example)? {
        for (index, sense) in senses.prefix(shown).enumerated() {
            if let example = sense.example { return (index, example) }
        }
        return nil
    }

    /// The name the share sheet shows: "gönül · Lügat".
    var shareTitle: String { "\(title) · Lügat" }

    var accessibilityDescription: String {
        let first = senses.first.map { " 1. \($0.text)" } ?? ""
        switch kind {
        case .entry: return "Lügat sözlük kartı: \(title).\(first)"
        case .proverb: return "Lügat atasözü kartı: \(title).\(first)"
        }
    }
}

extension ShareCard {
    /// The card for a headword's entries (homographs in order).
    init?(entries: [EntryDetail]) {
        guard let first = entries.first else { return nil }
        let senses = Self.senses(of: first)
        var meta: [String] = []
        if let pronunciation = first.entry.pronunciation, !pronunciation.isEmpty { meta.append(pronunciation) }
        if let tags = senses.first?.tags, !tags.isEmpty { meta.append(tags.map(\.text).joined(separator: ", ")) }
        if let origin = first.entry.displayLanguage { meta.append(origin) }
        self.init(
            kind: .entry,
            title: first.entry.word,
            homographNumeral: entries.count > 1 ? "I" : nil,
            meta: meta.isEmpty ? nil : meta.joined(separator: " · "),
            senses: senses,
            otherMeanings: entries.dropFirst().reduce(0) { $0 + $1.meanings.count }
        )
    }

    /// The card for a proverb or idiom and its own entry.
    init(proverb: String, entry: EntryDetail?) {
        self.init(
            kind: .proverb,
            title: proverb,
            homographNumeral: nil,
            meta: nil,
            senses: entry.map(Self.senses(of:)) ?? [],
            otherMeanings: 0
        )
    }

    private static func senses(of detail: EntryDetail) -> [Sense] {
        detail.meanings.enumerated().map { index, meaning in
            let example = meaning.examples.first { !($0.example.text ?? "").isEmpty }
            return Sense(
                number: index + 1,
                tags: meaning.properties.map { Tag(text: $0.fullName, isFigurative: figurative.contains($0.fullName)) },
                text: meaning.meaning.text,
                example: example.map { Example(text: $0.example.text ?? "", author: $0.author?.fullName) }
            )
        }
    }

    /// Sense labels set in the accent, as on the entry page.
    static let figurative: Set<String> = ["mecaz", "argo", "şaka yollu", "alay yollu"]
}
