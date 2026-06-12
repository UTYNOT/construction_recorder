import Foundation
import SwiftData

enum ModelContainerFactory {
    static let schema = Schema([
        Project.self,
        VoiceNote.self,
        VoiceSegment.self,
        RFI.self,
        RFIField.self,
        Attachment.self,
        SyncJob.self,
        UserAccount.self,
    ])

    static func makeModelContainer(inMemory: Bool = false, useBackendStore: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(
            useBackendStore ? "ObliBackendStore" : "ObliStore",
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )

        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            guard !inMemory else { throw error }

            // The on-disk store was created with an older, incompatible schema
            // and there is no versioned migration plan yet. Destroy the stale
            // store and start fresh instead of crashing at launch.
            try destroyStore(at: configuration.url)
            return try ModelContainer(for: schema, configurations: [configuration])
        }
    }

    private static func destroyStore(at storeURL: URL) throws {
        let fileManager = FileManager.default
        let relatedURLs = [
            storeURL,
            URL(fileURLWithPath: storeURL.path + "-shm"),
            URL(fileURLWithPath: storeURL.path + "-wal"),
        ]

        for url in relatedURLs where fileManager.fileExists(atPath: url.path) {
            try fileManager.removeItem(at: url)
        }
    }
}
