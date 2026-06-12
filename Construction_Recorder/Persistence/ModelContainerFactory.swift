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

    static func makeModelContainer(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(
            "ObliStore",
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )

        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
