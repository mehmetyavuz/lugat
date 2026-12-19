import Foundation
import GRDB
import Synchronization

/// The dictionary's read-only connection, reopened once if its file
/// descriptor goes stale.
///
/// On the simulator, a reinstall hard-links the new bundle's `gts.sqlite3`
/// to the old bundle's copy, and `containermanagerd` deletes that old copy a
/// few seconds later. Apple's SQLite reports the unlink as "vnode unlinked
/// while in use", invalidates the open descriptor, and every later query
/// fails with SQLITE_IOERR even though the file is intact. Opening it again
/// recovers, so a read that fails with SQLITE_IOERR reopens and retries once.
final class DictionaryConnection: Sendable {
    private let open: @Sendable () throws -> DatabaseQueue
    private let queue: Mutex<DatabaseQueue>

    init(open: @escaping @Sendable () throws -> DatabaseQueue) throws {
        self.open = open
        queue = Mutex(try open())
    }

    func read<T: Sendable>(_ value: @Sendable (Database) throws -> T) async throws -> T {
        let current = queue.withLock { $0 }
        do {
            return try await current.read(value)
        } catch let error as DatabaseError where error.resultCode == .SQLITE_IOERR {
            return try await reopen(replacing: current).read(value)
        }
    }

    /// Opens a fresh connection unless another reader already replaced
    /// `stale`, in which case that one is reused.
    private func reopen(replacing stale: DatabaseQueue) throws -> DatabaseQueue {
        try queue.withLock { queue in
            if queue === stale {
                queue = try open()
            }
            return queue
        }
    }
}
