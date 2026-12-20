import Foundation
import GRDB

enum DictionaryDatabase {
    /// Opens the bundled TDK dictionary read-only.
    ///
    /// The app bundle filesystem is immutable, so the connection must be
    /// read-only; never copy the database out of the bundle to "fix" a
    /// write error — the bundled file is the product.
    /// `resource` names another bundled database opened the same way, such
    /// as the definitions index.
    static func openBundled(resource: String = "gts") throws -> DatabaseQueue {
        // In the widget extension this resolves to the containing app's copy.
        guard let path = AppResources.url(forResource: resource, withExtension: "sqlite3")?.path else {
            throw DatabaseError(message: "\(resource).sqlite3 is missing from the app bundle")
        }
        var configuration = Configuration()
        configuration.readonly = true
        // Open with the SQLite `immutable=1` URI flag: the bundle file can never
        // change, so SQLite skips all locking and journal/WAL sidecar files —
        // which the read-only bundle directory could not hold anyway. Without
        // this, concurrent reads on the simulator can hit SQLITE_IOERR trying to
        // take advisory locks.
        let uri = "file:\(path)?immutable=1"
        return try DatabaseQueue(path: uri, configuration: configuration)
    }
}
