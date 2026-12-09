//
//  DecisionsMigration.swift
//  Cullen
//
//  Created by justin on 28/3/26.
//

import Foundation


final class DecisionsUrlToNameIdMigration: Migration {
    private let decisionsRepository: DecisionsRepository
    private let photosetsRepository: PhotosetsRepository

    init(
        decisionsRepository: DecisionsRepository,
        photosetsRepository: PhotosetsRepository
    ) {
        self.decisionsRepository = decisionsRepository
        self.photosetsRepository = photosetsRepository
    }

    func run(beforeWriting: () async throws -> Void) async throws {
        let photosetIds = try await photosetsRepository.getPhotosetIds()

        for photosetId in photosetIds {
            let decisions = try await decisionsRepository.load(for: photosetId)

            guard !decisions.isEmpty else {
                continue
            }

            let photoset = try await photosetsRepository.getPhotoset(id: photosetId)
            var migrated = decisions

            for photo in photoset.photos {
                let oldKey = photo.url.lastPathComponent

                guard let value = migrated[oldKey] else {
                    continue
                }

                migrated.removeValue(forKey: oldKey)
                migrated[photo.id] = value
            }

            guard migrated != decisions else {
                continue
            }

            try await beforeWriting()
            try await decisionsRepository.save(decisions: migrated, for: photosetId)
        }
    }
}
