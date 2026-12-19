import Foundation

/// One word's latest state on a device: what the phone and the watch exchange.
/// A removal is kept as a tombstone (`removed == true`) so it can win over an
/// older add on the other device.
struct SyncRecord: Codable, Hashable, Sendable {
    var word: String
    /// When the word was added (favorites) or viewed (history), or, for a
    /// tombstone, when it was removed.
    var date: Date
    var removed: Bool
}

/// Merges two devices' records: last writer wins, per word. Pure, so both
/// devices reach the same set whatever order the snapshots arrive in.
enum SyncMerge {
    /// Tombstones older than this are dropped to keep the payload small. A
    /// device offline for longer could bring a removed word back; that is the
    /// accepted cost.
    static let tombstoneLifetime: TimeInterval = 90 * 24 * 60 * 60

    /// - Parameters:
    ///   - liveCap: keeps only this many live (not removed) records, newest
    ///     first. Records over the cap are dropped without a tombstone; the
    ///     other device drops them too once it merges the same set.
    /// - Returns: the merged records, sorted by word.
    static func merge(
        _ local: [SyncRecord],
        _ remote: [SyncRecord],
        liveCap: Int? = nil,
        now: Date = .now
    ) -> [SyncRecord] {
        var latest: [String: SyncRecord] = [:]
        for record in local + remote {
            if let current = latest[record.word], !wins(record, over: current) { continue }
            latest[record.word] = record
        }

        var live = latest.values
            .filter { !$0.removed }
            .sorted { $0.date != $1.date ? $0.date > $1.date : $0.word < $1.word }
        if let liveCap, live.count > liveCap {
            live = Array(live.prefix(liveCap))
        }
        let horizon = now.addingTimeInterval(-tombstoneLifetime)
        let tombstones = latest.values.filter { $0.removed && $0.date >= horizon }

        return (live + tombstones).sorted { $0.word < $1.word }
    }

    /// The later change wins. On an exact tie the removal wins, so the result
    /// does not depend on which device merges.
    static func wins(_ candidate: SyncRecord, over current: SyncRecord) -> Bool {
        if candidate.date != current.date { return candidate.date > current.date }
        return candidate.removed && !current.removed
    }
}
