import Foundation

enum RFIKind: String, CaseIterable, Codable, Identifiable {
    case question = "Question"
    case request = "Request"

    var id: String { rawValue }
}

enum RFIStatus: String, CaseIterable, Codable, Identifiable {
    case draft = "Draft"
    case inReview = "In review"
    case readyToSync = "Ready to sync"
    case syncing = "Syncing"
    case synced = "Synced"
    case syncFailed = "Sync failed"
    case awaitingResponse = "Awaiting response"
    case responded = "Responded"
    case closed = "Closed"

    var id: String { rawValue }
}

enum VoiceNoteState: String, CaseIterable, Codable, Identifiable {
    case recording = "Recording"
    case savedLocally = "Saved locally"
    case transcribing = "Transcribing"
    case extractionFailed = "Extraction failed"
    case draft = "Draft"
    case readyToSync = "Ready to sync"
    case syncing = "Syncing"
    case synced = "Synced"
    case syncFailed = "Sync failed"
    case conflict = "Conflict"

    var id: String { rawValue }
}

enum RFIFieldSource: String, CaseIterable, Codable, Identifiable {
    case fromNote = "From note"
    case procore = "Procore"
    case email = "Email"
    case obli = "Obli"
    case edited = "Edited"
    case required = "Required"

    var id: String { rawValue }
}

enum AttachmentUploadState: String, CaseIterable, Codable, Identifiable {
    case local = "Local"
    case readyToUpload = "Ready to upload"
    case uploading = "Uploading"
    case uploaded = "Uploaded"
    case failed = "Failed"

    var id: String { rawValue }
}

enum SyncOperation: String, CaseIterable, Codable, Identifiable {
    case createRFI = "Create RFI"
    case updateRFI = "Update RFI"
    case uploadAttachment = "Upload attachment"
    case syncTranscript = "Sync transcript"
    case fetchStatus = "Fetch status"
    case logRFINote = "Log RFI note"

    var id: String { rawValue }
}

enum SyncJobState: String, CaseIterable, Codable, Identifiable {
    case queued = "Queued"
    case running = "Running"
    case succeeded = "Succeeded"
    case failed = "Failed"
    case conflict = "Conflict"

    var id: String { rawValue }
}
