import Foundation

struct LocalAttachmentStore: AttachmentStore {
    func persistAttachment(from sourceURL: URL, projectID: UUID) async throws -> URL {
        let destinationURL = try makeAttachmentURL(projectID: projectID, extension: sourceURL.pathExtension.isEmpty ? "dat" : sourceURL.pathExtension)
        try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
        return destinationURL
    }

    func persistAttachmentData(_ data: Data, suggestedExtension: String, projectID: UUID) async throws -> URL {
        let destinationURL = try makeAttachmentURL(projectID: projectID, extension: suggestedExtension)
        try data.write(to: destinationURL, options: [.atomic])
        return destinationURL
    }

    private func makeAttachmentURL(projectID: UUID, extension pathExtension: String) throws -> URL {
        let supportURL = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let attachmentURL = supportURL.appendingPathComponent("Attachments", isDirectory: true)
        try FileManager.default.createDirectory(at: attachmentURL, withIntermediateDirectories: true)

        return attachmentURL.appendingPathComponent("\(projectID.uuidString)-\(UUID().uuidString).\(pathExtension)")
    }
}
