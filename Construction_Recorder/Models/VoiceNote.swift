import Foundation
import SwiftData

@Model
final class VoiceNote: Identifiable {
    @Attribute(.unique) var localID: UUID
    var createdBy: String
    var createdAt: Date
    var updatedAt: Date
    var durationSeconds: Double
    var localAudioPath: String?
    var transcript: String
    var stateRawValue: String
    var associatedRFILocalID: UUID?
    var waveformSamples: [Double]

    var project: Project?

    var segments: [VoiceSegment]

    @Relationship(inverse: \Attachment.voiceNote)
    var attachments: [Attachment]

    var id: UUID { localID }

    var state: VoiceNoteState {
        get { VoiceNoteState(rawValue: stateRawValue) ?? .draft }
        set { stateRawValue = newValue.rawValue }
    }

    init(
        localID: UUID = UUID(),
        createdBy: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        durationSeconds: Double,
        localAudioPath: String? = nil,
        transcript: String,
        state: VoiceNoteState,
        associatedRFILocalID: UUID? = nil,
        waveformSamples: [Double] = [],
        project: Project? = nil,
        segments: [VoiceSegment] = [],
        attachments: [Attachment] = []
    ) {
        self.localID = localID
        self.createdBy = createdBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.durationSeconds = durationSeconds
        self.localAudioPath = localAudioPath
        self.transcript = transcript
        self.stateRawValue = state.rawValue
        self.associatedRFILocalID = associatedRFILocalID
        self.waveformSamples = waveformSamples
        self.project = project
        self.segments = segments
        self.attachments = attachments
    }
}
