import Foundation
import Testing
@testable import LugatApp

@Suite struct SyncMergeTests {
    private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)

    private func at(_ offset: TimeInterval) -> Date { now.addingTimeInterval(offset) }
    private func live(_ word: String, _ offset: TimeInterval) -> SyncRecord {
        SyncRecord(word: word, date: at(offset), removed: false)
    }
    private func removed(_ word: String, _ offset: TimeInterval) -> SyncRecord {
        SyncRecord(word: word, date: at(offset), removed: true)
    }

    @Test func unionOfDistinctWords() {
        let merged = SyncMerge.merge([live("kitap", -10)], [live("göz", -5)], now: now)
        #expect(merged == [live("göz", -5), live("kitap", -10)]) // sorted by word
    }

    @Test func laterRemovalWinsOverEarlierAdd() {
        let merged = SyncMerge.merge([live("su", -100)], [removed("su", -10)], now: now)
        #expect(merged == [removed("su", -10)])
    }

    @Test func laterAddWinsOverEarlierRemoval() {
        let merged = SyncMerge.merge([removed("su", -100)], [live("su", -10)], now: now)
        #expect(merged == [live("su", -10)])
    }

    @Test func removalWinsAnExactTie() {
        let a = SyncMerge.merge([live("el", -10)], [removed("el", -10)], now: now)
        let b = SyncMerge.merge([removed("el", -10)], [live("el", -10)], now: now)
        #expect(a == [removed("el", -10)])
        #expect(a == b)
    }

    @Test func laterAddKeepsItsDate() {
        let merged = SyncMerge.merge([live("ev", -100)], [live("ev", -10)], now: now)
        #expect(merged == [live("ev", -10)])
    }

    @Test func mergeIsCommutativeAndIdempotent() {
        let phone = [live("a", -50), removed("b", -20), live("c", -5), live("d", -1)]
        let watch = [removed("a", -10), live("b", -30), live("c", -40), removed("e", -2)]
        let ab = SyncMerge.merge(phone, watch, now: now)
        let ba = SyncMerge.merge(watch, phone, now: now)
        #expect(ab == ba)
        #expect(SyncMerge.merge(ab, ab, now: now) == ab)
        #expect(SyncMerge.merge(ab, phone, now: now) == ab)
        #expect(ab == [removed("a", -10), removed("b", -20), live("c", -5), live("d", -1), removed("e", -2)])
    }

    @Test func expiredTombstonesAreDropped() {
        let old = -SyncMerge.tombstoneLifetime - 1
        let merged = SyncMerge.merge([removed("eski", old), removed("yeni", -10)], [], now: now)
        #expect(merged == [removed("yeni", -10)])
    }

    @Test func liveCapKeepsNewestAndTombstones() {
        let local = (0..<5).map { live("w\($0)", TimeInterval(-$0)) } // w0 newest
        let remote = [removed("x", -100)]
        let merged = SyncMerge.merge(local, remote, liveCap: 3, now: now)
        #expect(merged.filter { !$0.removed }.map(\.word) == ["w0", "w1", "w2"])
        #expect(merged.contains(removed("x", -100)))
    }

    @Test func recordsRoundTripThroughJSON() throws {
        let records = [live("çiçek", -12.345), removed("ğ", -0.5)]
        let data = try JSONEncoder().encode(records)
        #expect(try JSONDecoder().decode([SyncRecord].self, from: data) == records)
    }
}

/// The stores applying a merge: two in-memory stores stand in for the phone
/// and the watch, exchanging `syncRecords` the way `UserDataSync` does.
@MainActor
@Suite struct StoreSyncTests {
    @Test func favoriteAddedOnOneDeviceAppearsOnTheOther() {
        let phone = FavoritesStore(inMemory: true)
        let watch = FavoritesStore(inMemory: true)
        phone.toggle("kitap")
        watch.merge(remote: phone.syncRecords)
        #expect(watch.isFavorite("kitap"))
        #expect(watch.favorites.first?.addedAt == phone.favorites.first?.addedAt)
    }

    @Test func removalSyncsAsTombstone() {
        let phone = FavoritesStore(inMemory: true)
        let watch = FavoritesStore(inMemory: true)
        phone.toggle("göz")
        watch.merge(remote: phone.syncRecords)
        watch.toggle("göz") // removed on the watch
        #expect(watch.favorites.isEmpty)
        #expect(watch.syncRecords.first?.removed == true)

        phone.merge(remote: watch.syncRecords)
        #expect(phone.isFavorite("göz") == false)
        #expect(phone.favorites.isEmpty)
    }

    @Test func reAddAfterRemovalWins() {
        let phone = FavoritesStore(inMemory: true)
        let watch = FavoritesStore(inMemory: true)
        phone.toggle("su")
        phone.toggle("su") // removed
        watch.merge(remote: phone.syncRecords)
        watch.toggle("su") // added again, later
        phone.merge(remote: watch.syncRecords)
        #expect(phone.isFavorite("su"))
        #expect(phone.favorites.count == 1)
    }

    @Test func mergeKeepsDateOrder() {
        let phone = FavoritesStore(inMemory: true)
        let remote = [
            SyncRecord(word: "bir", date: .now.addingTimeInterval(-30), removed: false),
            SyncRecord(word: "üç", date: .now.addingTimeInterval(-10), removed: false),
            SyncRecord(word: "iki", date: .now.addingTimeInterval(-20), removed: false),
        ]
        phone.merge(remote: remote)
        #expect(phone.favorites.map(\.headword) == ["üç", "iki", "bir"])
    }

    @Test func mergeDoesNotReportALocalChange() {
        let store = FavoritesStore(inMemory: true)
        var calls = 0
        store.onLocalChange = { calls += 1 }
        store.merge(remote: [SyncRecord(word: "el", date: .now, removed: false)])
        #expect(calls == 0)
        store.toggle("ev")
        #expect(calls == 1)
    }

    @Test func bothSidesConverge() {
        let phone = FavoritesStore(inMemory: true)
        let watch = FavoritesStore(inMemory: true)
        phone.toggle("a")
        watch.toggle("b") // made while apart
        let mergedOnWatch = watch.merge(remote: phone.syncRecords)
        let mergedOnPhone = phone.merge(remote: watch.syncRecords)
        #expect(mergedOnWatch == mergedOnPhone)
        #expect(Set(phone.favorites.map(\.headword)) == ["a", "b"])
        #expect(Set(watch.favorites.map(\.headword)) == ["a", "b"])
    }

    @Test func historyMergeAppliesCapAndClear() {
        let phone = HistoryStore(inMemory: true)
        let watch = HistoryStore(inMemory: true)
        for index in 0..<HistoryStore.cap {
            phone.record("p\(index)")
        }
        watch.record("w") // newest of all
        watch.merge(remote: phone.syncRecords)
        #expect(watch.entries.count == HistoryStore.cap)
        #expect(watch.entries.first?.headword == "w")
        #expect(!watch.entries.contains { $0.headword == "p0" }) // oldest dropped
        phone.merge(remote: watch.syncRecords)
        #expect(phone.entries.map(\.headword) == watch.entries.map(\.headword))

        watch.clear()
        phone.merge(remote: watch.syncRecords)
        #expect(phone.entries.isEmpty)
    }
}
