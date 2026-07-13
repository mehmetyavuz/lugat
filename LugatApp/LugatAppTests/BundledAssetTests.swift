import Foundation
import Testing

/// Phase 0 smoke tests: the read-only dictionary assets must ship inside the app bundle.
struct BundledAssetTests {
    @Test func databaseShipsInBundle() throws {
        let url = try #require(Bundle.main.url(forResource: "gts", withExtension: "sqlite3"))
        let size = try #require(
            try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int
        )
        #expect(size > 20_000_000, "gts.sqlite3 should be the full 24 MB dictionary")
    }

    @Test func autocompleteFilesShipInBundle() {
        #expect(Bundle.main.url(forResource: "autocomplete", withExtension: "json") != nil)
        #expect(Bundle.main.url(forResource: "autocompleteSapka", withExtension: "json") != nil)
    }
}
