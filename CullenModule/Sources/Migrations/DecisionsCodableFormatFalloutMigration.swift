//
//  DecisionsCodableFormatFalloutMigration.swift
//  Cullen
//
//  Created by justin on 28/3/26.
//

import Foundation
import JustKitten


final class DecisionsCodableFormatFalloutMigration: Migration {
    private enum Constants {
        static let directoryName = "Cullen"
        static let subdirectory  = "decisions"
    }

    private let photosetsRepository: PhotosetsRepository
    private let fileManager: FileManager

    private lazy var directory = fileManager
        .urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first?
        .appending(component: Constants.directoryName)
        .appending(component: Constants.subdirectory)

    init(
        photosetsRepository: PhotosetsRepository,
        fileManager: FileManager
    ) {
        self.photosetsRepository = photosetsRepository
        self.fileManager = fileManager
    }

    func run(beforeWriting: BeforeWriting) async throws {
        guard let directory else {
            return
        }

        let photosetIds = try await photosetsRepository.getPhotosetIds()

        for photosetId in photosetIds {
            let photosetDecisionsURL = directory.appending(component: "\(photosetId).json")

            guard fileManager.fileExists(atPath: photosetDecisionsURL.path()),
                  let corrupted = try? [PhotoId: [String: [String: String]]].fromJson(at: photosetDecisionsURL) else {
                continue
            }

            let migrated = corrupted.compactMapValues { dict in
                guard dict.count == 1 else {
                    fatalError("Corrupted corrupted: \(dict)???")
                }

                return Decision(rawValue: dict.keys.first!)
            }

            try await beforeWriting()
            try migrated.toJson(at: photosetDecisionsURL)
        }
    }
}
