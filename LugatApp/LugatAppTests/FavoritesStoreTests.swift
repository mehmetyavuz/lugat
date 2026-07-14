import Foundation
import Testing
@testable import LugatApp

@MainActor
@Suite struct FavoritesStoreTests {
    private func makeStore() -> FavoritesStore {
        FavoritesStore(inMemory: true)
    }

    @Test func togglingAddsThenRemoves() {
        let store = makeStore()
        #expect(store.isFavorite("kitap") == false)

        store.toggle("kitap")
        #expect(store.isFavorite("kitap"))
        #expect(store.favorites.map(\.headword) == ["kitap"])

        store.toggle("kitap")
        #expect(store.isFavorite("kitap") == false)
        #expect(store.favorites.isEmpty)
    }

    @Test func togglingIsIdempotentPerWord() {
        let store = makeStore()
        store.toggle("göz")
        store.toggle("göz") // remove
        store.toggle("göz") // add again
        #expect(store.favorites.filter { $0.headword == "göz" }.count == 1)
        #expect(store.isFavorite("göz"))
    }

    @Test func mostRecentlyAddedComesFirst() {
        let store = makeStore()
        store.toggle("bir")
        store.toggle("iki")
        store.toggle("üç")
        // Reverse-chronological order.
        #expect(store.favorites.first?.headword == "üç")
        #expect(Set(store.favorites.map(\.headword)) == ["bir", "iki", "üç"])
    }

    @Test func removeByHeadword() {
        let store = makeStore()
        store.toggle("el")
        store.toggle("su")
        store.remove("el")
        #expect(store.isFavorite("el") == false)
        #expect(store.favorites.map(\.headword) == ["su"])
    }

    @Test func removeAtOffsets() {
        let store = makeStore()
        store.toggle("a")
        store.toggle("b")
        store.toggle("c") // favorites: [c, b, a]
        store.remove(at: IndexSet(integer: 0)) // remove "c"
        #expect(store.isFavorite("c") == false)
        #expect(store.favorites.count == 2)
    }
}
