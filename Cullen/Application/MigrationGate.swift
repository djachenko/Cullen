//
//  MigrationGate.swift
//  Cullen
//

import Foundation
import Observation


/// Keeps the feed hidden until startup migrations finish.
///
/// Feed cards read decisions to calculate their statistics. If they load before a
/// migration rewrites the decision files, `DecisionsUseCaseImpl` can cache the old
/// values and keep serving them for the rest of the session.
@MainActor
@Observable
final class MigrationGate {
    private(set) var isReady = false

    private let migrationService: MigrationService

    init(migrationService: MigrationService) {
        self.migrationService = migrationService
    }

    func open() async {
        guard !isReady else {
            return
        }

        await migrationService.runMigrations()

        isReady = true
    }
}
