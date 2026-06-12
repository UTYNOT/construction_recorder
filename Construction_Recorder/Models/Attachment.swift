import Foundation
import SwiftData

@Model
final class Attachment: Identifiable {
    @Attribute(.unique) var localID: UUID
    var localFilePath: String
    var thumbnailPath: String?
    var mimeType: String
    var uploadStateRawValue: String
    var procoreAttachmentID: String?
    var capturedAt: Date
    var projectName: String
    var uploadedBy: String

    var rfi: RFI?

    var voiceNote: VoiceNote?

    var id: UUID { localID }

    var uploadState: AttachmentUploadState {
        get { AttachmentUploadState(rawValue: uploadStateRawValue) ?? .local }
        set { uploadStateRawValue = newValue.rawValue }
    }

    init(
        localID: UUID = UUID(),
        localFilePath: String,
        thumbnailPath: String? = nil,
        mimeType: String,
        uploadState: AttachmentUploadState,
        procoreAttachmentID: String? = nil,
        capturedAt: Date = Date(),
        projectName: String,
        uploadedBy: String,
        rfi: RFI? = nil,
        voiceNote: VoiceNote? = nil
    ) {
        self.localID = localID
        self.localFilePath = localFilePath
        self.thumbnailPath = thumbnailPath
        self.mimeType = mimeType
        self.uploadStateRawValue = uploadState.rawValue
        self.procoreAttachmentID = procoreAttachmentID
        self.capturedAt = capturedAt
        self.projectName = projectName
        self.uploadedBy = uploadedBy
        self.rfi = rfi
        self.voiceNote = voiceNote
    }
}
