import Foundation
@testable import LugatApp

/// Shared fixtures for the read-only unit tests.
enum TestSupport {
    /// One shared read-only connection for every suite that reads the bundled
    /// database. `DatabaseQueue` serializes reads and is `Sendable`, so this is
    /// safe under Swift Testing's parallel execution. (SQLITE_IOERR flakes on
    /// the simulator came from a reinstall unlinking the old bundle's copy of
    /// the file; `DictionaryConnection` reopens and retries.)
    static let repository = try! DictionaryRepository.bundled()
}
