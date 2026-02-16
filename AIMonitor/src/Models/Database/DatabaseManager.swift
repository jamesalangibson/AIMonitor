import Foundation
import GRDB

final class DatabaseManager: Sendable {
    let dbPool: DatabasePool

    init() throws {
        let appSupportURL = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let dbDirectoryURL = appSupportURL.appendingPathComponent(AppConfig.databaseDirectoryName, isDirectory: true)
        try FileManager.default.createDirectory(at: dbDirectoryURL, withIntermediateDirectories: true)

        let dbURL = dbDirectoryURL.appendingPathComponent(AppConfig.databaseFileName)
        dbPool = try DatabasePool(path: dbURL.path)
        try AppMigrations.migrator.migrate(dbPool)
    }

    init(inMemory: Bool) throws {
        dbPool = try DatabasePool(path: ":memory:")
        try AppMigrations.migrator.migrate(dbPool)
    }
}
