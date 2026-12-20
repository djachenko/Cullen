//
//  MigrationsAssembly.swift
//  Cullen
//
//  Created by justin on 28/3/26.
//

import Swinject
import JustKittenDI
import SwinjectAutoregistration


final class MigrationsAssembly: Assembly {
    func assemble(container: Container) {
        container.register([Migration].self) { resolver in
            [
                resolver ~> DecisionsCodableFormatFalloutMigration.self,
                resolver ~> DecisionsUrlToNameIdMigration.self,
                resolver ~> DecisionsRemoveSuffixMigration.self,
            ]
        }

        container.autoregister(MigrationService.init)
            .inObjectScope(.container)

        container.autoregister(DecisionsUrlToNameIdMigration.init)
        container.autoregister(DecisionsCodableFormatFalloutMigration.init)
        container.autoregister(DecisionsRemoveSuffixMigration.init)
    }
}
