import Foundation
@testable import LugatApp

/// Shared fixtures for the read-only unit tests.
enum TestSupport {
    /// One shared read-only connection for every suite that reads the bundled
    /// database. `DatabaseQueue` serializes reads and is `Sendable`, so this is
    /// safe under Swift Testing's parallel execution — and it minimizes the
    /// number of concurrent opens of the bundled file on the simulator, which
    /// can otherwise flake with SQLITE_IOERR.
    static let repository = try! DictionaryRepository.bundled()
}
