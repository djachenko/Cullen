import Foundation
import Testing
@testable import CullenModule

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

    @Test
    func runsKeyedMigrationOnce() async throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let migration = SpyMigration(key: "decisions_remove_prefix_migration")

        await MigrationService(migrations: [migration], userDefaults: defaults, backupUseCase: SpyBackup()).runMigrations()
        await MigrationService(migrations: [migration], userDefaults: defaults, backupUseCase: SpyBackup()).runMigrations()

        #expect(migration.runs == 1)
        #expect(defaults.bool(forKey: "decisions_remove_prefix_migration"))
    }

    // nil означает «каждый запуск» — на этом держатся идемпотентные миграции.
    @Test
    func runsUnkeyedMigrationEveryTime() async throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let migration = SpyMigration(key: nil)

        await MigrationService(migrations: [migration], userDefaults: defaults, backupUseCase: SpyBackup()).runMigrations()
        await MigrationService(migrations: [migration], userDefaults: defaults, backupUseCase: SpyBackup()).runMigrations()

        #expect(migration.runs == 2)
    }

    @Test
    func skipsMigrationAlreadyMarkedDone() async throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        defaults.set(true, forKey: "already_done")
        let migration = SpyMigration(key: "already_done")

        await MigrationService(migrations: [migration], userDefaults: defaults, backupUseCase: SpyBackup()).runMigrations()

        #expect(migration.runs == 0)
    }

    // Упавшая миграция не должна помечаться выполненной, иначе повтора не будет никогда.
    @Test
    func keepsFailedMigrationUnmarked() async throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let migration = SpyMigration(key: "failing", error: MigrationTestError.boom)

        await MigrationService(migrations: [migration], userDefaults: defaults, backupUseCase: SpyBackup()).runMigrations()

        #expect(migration.runs == 1)
        #expect(defaults.bool(forKey: "failing") == false)
    }

    @Test
    func continuesAfterFailure() async throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let failing = SpyMigration(key: nil, error: MigrationTestError.boom)
        let following = SpyMigration(key: nil)

        await MigrationService(migrations: [failing, following], userDefaults: defaults, backupUseCase: SpyBackup()).runMigrations()

        #expect(following.runs == 1)
    }

    // Порядок важен: снимок decisions обязан лечь до того, как кто-то начнёт писать.
    @Test
    func runsMigrationsInOrder() async throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let order = OrderRecorder()
        let first = SpyMigration(key: nil, name: "first", recorder: order)
        let second = SpyMigration(key: nil, name: "second", recorder: order)

        await MigrationService(migrations: [first, second], userDefaults: defaults, backupUseCase: SpyBackup()).runMigrations()

        #expect(order.names == ["first", "second"])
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

    func run(beforeWriting: BeforeWriting) async throws {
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

private enum MigrationTestError: Error {
    case boom
}

private final class OrderRecorder {
    private(set) var names: [String] = []

    func record(_ name: String) {
        names.append(name)
    }
}

private final class SpyMigration: Migration {
    let key: String?

    private(set) var runs = 0

    private let error: Error?
    private let name: String
    private let recorder: OrderRecorder?

    init(key: String?, error: Error? = nil, name: String = "", recorder: OrderRecorder? = nil) {
        self.key = key
        self.error = error
        self.name = name
        self.recorder = recorder
    }

    func run(beforeWriting: BeforeWriting) async throws {
        runs += 1
        recorder?.record(name)

        if let error {
            throw error
        }
    }
}
