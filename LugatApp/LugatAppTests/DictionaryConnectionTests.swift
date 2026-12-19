import Foundation
import GRDB
import Synchronization
import Testing
@testable import LugatApp

@Suite struct DictionaryConnectionTests {
    /// Reproduces the simulator reinstall: the open file has a second hard
    /// link, and removing that link invalidates the open descriptor. The read
    /// must still succeed by reopening the (intact) file.
    @Test func readRecoversAfterAHardLinkIsRemoved() async throws {
        let folder = FileManager.default.temporaryDirectory
            .appending(path: "DictionaryConnectionTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        let file = folder.appending(path: "words.sqlite3")
        let writer = try DatabaseQueue(path: file.path)
        try await writer.write { db in
            try db.execute(sql: "CREATE TABLE word (text TEXT)")
            // Enough pages that the second read has to go to the file.
            try db.execute(sql: """
                WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 2000)
                INSERT INTO word SELECT 'kitap' || printf('%0500d', i) FROM n
                """)
        }
        try writer.close()

        let oldCopy = folder.appending(path: "old-copy.sqlite3")
        try FileManager.default.linkItem(at: file, to: oldCopy)

        let opens = Mutex(0)
        let connection = try DictionaryConnection {
            opens.withLock { $0 += 1 }
            var configuration = Configuration()
            configuration.readonly = true
            // No page cache, so every read touches the file descriptor.
            configuration.prepareDatabase { db in try db.execute(sql: "PRAGMA cache_size = 0") }
            return try DatabaseQueue(path: "file:\(file.path)?immutable=1", configuration: configuration)
        }
        let first = try await connection.read { db in try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM word") }
        #expect(first == 2000)

        try FileManager.default.removeItem(at: oldCopy)

        let second = try await connection.read { db in
            try Int.fetchOne(db, sql: "SELECT SUM(LENGTH(text)) FROM word")
        }
        #expect(second == 2000 * 505)
        #expect(opens.withLock { $0 } == 2, "the stale connection should have been reopened once")
    }

    /// Errors other than SQLITE_IOERR are not retried.
    @Test func otherErrorsAreNotRetried() async throws {
        let opens = Mutex(0)
        let connection = try DictionaryConnection {
            opens.withLock { $0 += 1 }
            return try DatabaseQueue()
        }
        await #expect(throws: DatabaseError.self) {
            try await connection.read { db in try Int.fetchOne(db, sql: "SELECT * FROM missing") }
        }
        #expect(opens.withLock { $0 } == 1)
    }
}
