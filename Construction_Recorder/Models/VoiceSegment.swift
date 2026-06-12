import Foundation
import SwiftData

@Model
final class VoiceSegment: Identifiable {
    @Attribute(.unique) var localID: UUID
    var segmentIndex: Int
    var durationSeconds: Double
    var localAudioPath: String?
    var transcript: String
    var createdAt: Date

    var voiceNote: VoiceNote?

    var id: UUID { localID }

    init(
        localID: UUID = UUID(),
        segmentIndex: Int,
        durationSeconds: Double,
        localAudioPath: String? = nil,
        transcript: String,
        createdAt: Date = Date(),
        voiceNote: VoiceNote? = nil
    ) {
        self.localID = localID
        self.segmentIndex = segmentIndex
        self.durationSeconds = durationSeconds
        self.localAudioPath = localAudioPath
        self.transcript = transcript
        self.createdAt = createdAt
        self.voiceNote = voiceNote
    }
}
