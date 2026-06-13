import AVFoundation
import Foundation

actor LocalAudioPlaybackService: NSObject, AudioPlaybackService, AVAudioPlayerDelegate {
    private var player: AVAudioPlayer?
    private var finishContinuation: CheckedContinuation<Void, Never>?

    func play(url: URL) async throws {
        finishCurrentPlayback()
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .spokenAudio)
        try session.setActive(true)
        let player = try AVAudioPlayer(contentsOf: url)
        player.delegate = self
        player.prepareToPlay()
        guard player.play() else {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            throw AudioPlaybackError.playbackDidNotStart
        }
        self.player = player

        // Suspend until playback finishes or stop() is called, so callers can
        // reset their play/stop UI state when audio ends on its own.
        await withCheckedContinuation { continuation in
            finishContinuation = continuation
        }
    }

    func stop() {
        finishCurrentPlayback()
    }

    private func finishCurrentPlayback() {
        player?.stop()
        player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        finishContinuation?.resume()
        finishContinuation = nil
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { await stop() }
    }
}

enum AudioPlaybackError: LocalizedError {
    case playbackDidNotStart

    var errorDescription: String? {
        "The saved recording could not start playback."
    }
}
