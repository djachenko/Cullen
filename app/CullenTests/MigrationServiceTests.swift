import Foundation
import Testing
@testable import Cullen

struct MigrationServiceTests {
    @Test
    func skipsBackupOnLaunchWithoutChanges() async throws {
        let defaults = try makeDefaults()
        let backup = SpyBackup()
        let events = MigrationEvents()
        let migration = TestMigration(events: events, writes: [])
        let service = MigrationService(migrations: [migration], userDefaults: defaults, backupUseCase: backup)

        await service.runMigrations()
        await service.runMigrations()

        #expect(events.values.isEmpty)
        #expect(backup.forcedCalls.isEmpty)
    }

    @Test
    func takesOneBackupBeforeAllWritesAndSkipsCompletedMigrationsOnNextLaunch() async throws {
        let defaults = try makeDefaults()
        let events = MigrationEvents()
        let backup = SpyBackup { events.values.append("backup") }
        let first = TestMigration(key: "first", events: events, writes: ["first write", "second write"])
        let second = TestMigration(key: "second", events: events, writes: ["third write"])
        let service = MigrationService(migrations: [first, second], userDefaults: defaults, backupUseCase: backup)

        await service.runMigrations()
        await service.runMigrations()

        #expect(events.values == ["backup", "first write", "second write", "third write"])
        #expect(backup.forcedCalls == [true])
        #expect(defaults.bool(forKey: "first"))
        #expect(defaults.bool(forKey: "second"))
    }

    @Test
    func leavesDecisionsUntouchedWhenBackupFailsAndRetriesOnNextLaunch() async throws {
        let defaults = try makeDefaults()
        let backup = SpyBackup { throw BackupError.failed }
        let events = MigrationEvents()
        let migration = TestMigration(key: "pending", events: events, writes: ["write"])
        let service = MigrationService(migrations: [migration], userDefaults: defaults, backupUseCase: backup)

        await service.runMigrations()

        #expect(backup.forcedCalls == [true])
        #expect(events.values.isEmpty)
        #expect(!defaults.bool(forKey: "pending"))

        backup.onExecute = {}
        await service.runMigrations()

        #expect(backup.forcedCalls == [true, true])
        #expect(events.values == ["write"])
        #expect(defaults.bool(forKey: "pending"))
    }

    private func makeDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "MigrationServiceTests.\(UUID())"))
    }
}

private enum BackupError: Error {
    case failed
}

private final class MigrationEvents {
    var values: [String] = []
}

private struct TestMigration: Migration {
    var key: String? = nil
    let events: MigrationEvents
    let writes: [String]

    func run(beforeWriting: () async throws -> Void) async throws {
        for write in writes {
            try await beforeWriting()
            events.values.append(write)
        }
    }
}

private final class SpyBackup: BackupDecisionsUseCase {
    private(set) var forcedCalls: [Bool] = []
    var onExecute: () throws -> Void

    init(onExecute: @escaping () throws -> Void = {}) {
        self.onExecute = onExecute
    }

    func execute(force: Bool) async throws {
        forcedCalls.append(force)
        try onExecute()
    }
}
