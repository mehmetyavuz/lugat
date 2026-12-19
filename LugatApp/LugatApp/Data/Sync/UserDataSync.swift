import Foundation
import WatchConnectivity

/// Keeps favorites and history the same on the iPhone and the Apple Watch.
///
/// Each device sends its whole state (tombstones included) as the
/// WatchConnectivity application context. The system keeps only the latest
/// context and delivers it when the other device is next available, so
/// changes made with the phone out of range sync later on their own. The
/// receiver merges it with `SyncMerge` (last writer wins per word) and, if
/// it knew something the sender did not, sends the merged state back.
@MainActor
final class UserDataSync: NSObject {
    private enum Key {
        static let favorites = "favorites"
        static let history = "history"
    }

    private let favorites: FavoritesStore
    private let history: HistoryStore

    init(favorites: FavoritesStore, history: HistoryStore) {
        self.favorites = favorites
        self.history = history
        super.init()
    }

    /// Activates the session; call once at launch. No-op where
    /// WatchConnectivity is unsupported (iPad).
    func start() {
        guard WCSession.isSupported() else { return }
        favorites.onLocalChange = { [weak self] in self?.send() }
        history.onLocalChange = { [weak self] in self?.send() }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    /// Sends the full local state. Fails quietly when there is no counterpart
    /// (no paired watch, watch app not installed): activation sends again.
    private func send() {
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        #if os(iOS)
        guard session.isPaired, session.isWatchAppInstalled else { return }
        #endif
        let encoder = JSONEncoder()
        guard
            let favoritesData = try? encoder.encode(favorites.syncRecords),
            let historyData = try? encoder.encode(history.syncRecords)
        else { return }
        try? session.updateApplicationContext([
            Key.favorites: favoritesData,
            Key.history: historyData,
        ])
    }

    /// Merges the other device's state; sends back if the merge differs from
    /// what it sent (so both sides converge without ping-pong).
    private func receive(_ payload: Payload) {
        let now = Date.now
        let remoteFavorites = payload.favorites
        let remoteHistory = payload.history
        let mergedFavorites = favorites.merge(remote: remoteFavorites, now: now)
        let mergedHistory = history.merge(remote: remoteHistory, now: now)
        let favoritesDiffer = mergedFavorites != SyncMerge.merge(remoteFavorites, [], now: now)
        let historyDiffer = mergedHistory != SyncMerge.merge(remoteHistory, [], liveCap: HistoryStore.cap, now: now)
        if favoritesDiffer || historyDiffer {
            send()
        }
    }

    /// The decoded application context. Missing or unreadable keys decode as
    /// empty, which merges as "nothing new".
    fileprivate struct Payload: Sendable {
        var favorites: [SyncRecord] = []
        var history: [SyncRecord] = []

        init(_ context: [String: Any]) {
            let decoder = JSONDecoder()
            if let data = context[Key.favorites] as? Data {
                favorites = (try? decoder.decode([SyncRecord].self, from: data)) ?? []
            }
            if let data = context[Key.history] as? Data {
                history = (try? decoder.decode([SyncRecord].self, from: data)) ?? []
            }
        }
    }
}

extension UserDataSync: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: (any Error)?
    ) {
        guard activationState == .activated else { return }
        // The last context received, possibly while this app was not running.
        // Merging it (even when empty) also sends our state if it is newer.
        let payload = Payload(session.receivedApplicationContext)
        Task { @MainActor in self.receive(payload) }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        let payload = Payload(applicationContext)
        Task { @MainActor in self.receive(payload) }
    }

    #if os(iOS)
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        // The user switched to another watch: activate for the new one.
        session.activate()
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        // The watch app may have just been installed.
        Task { @MainActor in self.send() }
    }
    #endif
}
