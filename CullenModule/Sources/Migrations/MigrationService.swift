//
//  MigrationService.swift
//  Cullen
//
//  Created by justin on 28/3/26.
//

import Foundation


protocol Migration {
    typealias BeforeWriting = () async throws -> Void

    /// nil = запускать каждый раз
    var key: String? { get }

    /// Вызывать beforeWriting непосредственно перед каждой записью решений.
    func run(beforeWriting: BeforeWriting) async throws
}

extension Migration {
    var key: String? {
        nil
    }
}

final class MigrationService {
    private let migrations: [any Migration]
    private let userDefaults: UserDefaults
    private let backupUseCase: BackupDecisionsUseCase

    init(
        migrations: [Migration],
        userDefaults: UserDefaults,
        backupUseCase: BackupDecisionsUseCase
    ) {
        self.migrations = migrations
        self.userDefaults = userDefaults
        self.backupUseCase = backupUseCase
    }

    func runMigrations() async {
        var hasBackup = false

        for migration in migrations {
            let shouldRun = migration.key.map {
                !userDefaults.bool(forKey: $0)
            } ?? true

            guard shouldRun else {
                continue
            }

            do {
                try await migration.run {
                    guard !hasBackup else {
                        return
                    }

                    try await backupUseCase.execute(force: true)
                    hasBackup = true
                }

                if let key = migration.key {
                    userDefaults.set(true, forKey: key)
                }
            } catch {
                print("[MigrationService] Migration \(migration.key ?? "(always-run)") failed: \(error)")
            }
        }
    }
}
