import Appa
import SwiftUI
import JustKittenDI
import ParaMap
import Swinject
import SwinjectAutoregistration

@MainActor
public final class CullenModule: AppaModule {
    public static let title = "Cullen"
    public static let symbol = "photo.on.rectangle"
    private let gate: MigrationGate

    public init() {
        KingfisherConfiguration.configure()
        gate = Cullen.resolver ~> MigrationGate.self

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

    public func rootView() -> some View {
        CullenRootView(gate: gate)
    }
}

private struct CullenRootView: View {
    @State var gate: MigrationGate

    var body: some View {
        Group {
            if gate.isReady {
                Cullen.resolver ~> (AppCoordinatorView.self, with: AppDestination.photosetFeed)
            } else {
                ProgressView()
            }
        }
    }
}

enum Cullen {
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
