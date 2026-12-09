//
//  CullenApp.swift
//  Cullen
//
//  App Entry Point
//

import SwiftUI
import Swinject
import SwinjectAutoregistration

@main
struct Cullen: App {
    @State private var gate: MigrationGate

    init() {
        KingfisherConfiguration.configure()

        let gate = Cullen.resolver ~> MigrationGate.self
        _gate = State(initialValue: gate)

        // Scheduling signing-expiration reminders can trigger the iOS notification
        // permission dialog via UNUserNotificationCenter.requestAuthorization.
        // Run this separately so migrations can finish while iOS waits for a response.
        Task {
            await (Cullen.resolver ~> (SigningExpirationService.self, with: LogCategory.app))
                .scheduleExpirationNotifications()
        }

        Task {
            await gate.open()

            try? await (Cullen.resolver ~> BackupDecisionsUseCase.self).execute(force: false)

            await (Cullen.resolver ~> ResumeOfflineSyncUseCase.self).execute()
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if gate.isReady {
                    Cullen.resolver ~> (AppCoordinatorView.self, with: AppDestination.photosetFeed)
                } else {
                    ProgressView()
                }
            }
        }
    }
}

extension Cullen {
    static let resolver = Assembler([
        RepositoriesAssembly(),
        UseCasesAssembly(),
        PhotosetFeedAssembly(),
        PhotosetDetailAssembly(),
        PhotoViewerAssembly(),
        AppAssembly(),
        SystemAssembly(),
        MigrationsAssembly(),
        LoggingAssembly(),
    ]).resolver
}
