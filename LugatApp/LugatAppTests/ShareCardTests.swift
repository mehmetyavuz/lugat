import Foundation
import Testing
import UIKit
@testable import LugatApp

@MainActor
struct ShareCardTests {
    @Test func entryCardTakesTheFirstHomographAndCountsTheRest() async throws {
        let entries = try await TestSupport.repository.entries(matching: "yüz")
        #expect(entries.count > 1, "yüz has homographs")
        let card = try #require(ShareCard(entries: entries))
        #expect(card.kind == .entry)
        #expect(card.title == "yüz")
        #expect(card.homographNumeral == "I")
        #expect(card.senses.count == entries[0].meanings.count)
        #expect(card.remaining(afterShowing: 3)
            == card.senses.count - 3 + entries.dropFirst().reduce(0) { $0 + $1.meanings.count })
    }

    @Test func metaLineJoinsTagsAndOrigin() async throws {
        let card = try #require(ShareCard(entries: try await TestSupport.repository.entries(matching: "kitap")))
        #expect(card.homographNumeral == nil)
        let meta = try #require(card.meta)
        #expect(meta.contains("isim"))
        #expect(meta.contains("Arapça"))
    }

    @Test func exampleIsTheFirstAmongTheShownMeanings() {
        let card = ShareCard.preview
        let example = card.example(within: 3)
        #expect(example?.index == 0)
        #expect(ShareCard(kind: .entry, title: "x", homographNumeral: nil, meta: nil,
                          senses: [card.senses[2]], otherMeanings: 0).example(within: 1) == nil)
    }

    @Test func proverbCardHasItsOwnLabel() async throws {
        let card = ShareCard(proverb: "kitabı kapamak", entry: nil)
        #expect(card.kind == .proverb)
        #expect(card.senses.isEmpty)
        #expect(card.accessibilityDescription == "Lügat atasözü kartı: kitabı kapamak.")
    }

    @Test func rendersAt1080By1350() throws {
        let image = try #require(ShareCardRenderer.image(for: .preview))
        #expect(image.size.width * image.scale == 1080)
        #expect(image.size.height * image.scale == 1350)
    }
}
