import Foundation
import Testing
@testable import LugatApp

@MainActor
@Suite struct HistoryStoreTests {
    private func makeStore() -> HistoryStore {
        HistoryStore(inMemory: true)
    }

    @Test func recordingAddsEntries() {
        let store = makeStore()
        store.record("kitap")
        store.record("göz")
        #expect(Set(store.entries.map(\.headword)) == ["kitap", "göz"])
    }

    @Test func mostRecentComesFirst() {
        let store = makeStore()
        store.record("bir")
        store.record("iki")
        #expect(store.entries.first?.headword == "iki")
    }

    @Test func revisitDedupesAndBumpsToTop() {
        let store = makeStore()
        store.record("bir")
        store.record("iki")
        store.record("bir") // revisit
        #expect(store.entries.map(\.headword) == ["bir", "iki"])
        #expect(store.entries.count == 2)
    }

    @Test func removeAtOffsets() {
        let store = makeStore()
        store.record("a")
        store.record("b") // [b, a]
        store.remove(at: IndexSet(integer: 0)) // remove "b"
        #expect(store.entries.map(\.headword) == ["a"])
    }

    @Test func clearEmptiesHistory() {
        let store = makeStore()
        store.record("a")
        store.record("b")
        store.clear()
        #expect(store.entries.isEmpty)
    }

    @Test func trimsToCap() {
        let store = makeStore()
        for index in 0..<(HistoryStore.cap + 10) {
            store.record("word\(index)")
        }
        #expect(store.entries.count == HistoryStore.cap)
        // The most recent survive; the oldest are dropped.
        #expect(store.entries.first?.headword == "word\(HistoryStore.cap + 9)")
        #expect(!store.entries.contains { $0.headword == "word0" })
    }
}
