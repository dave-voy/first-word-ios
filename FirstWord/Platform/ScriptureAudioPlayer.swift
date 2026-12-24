import AVFoundation
import Foundation
import MediaPlayer
import Observation

@MainActor
@Observable
public final class ScriptureAudioPlayer: NSObject, AVSpeechSynthesizerDelegate {
    public private(set) var isPlaying = false
    public private(set) var isPaused = false
    public private(set) var currentTitle = ""
    public private(set) var currentVerseIndex = 0
    public private(set) var speechRate: Float = 0.50
    public private(set) var pitch: Float = 1.0

    private let synthesizer = AVSpeechSynthesizer()
    private var versesQueue: [BibleVerseRecord] = []

    public override init() {
        super.init()
        synthesizer.delegate = self
        setupRemoteCommands()
    }

    public func play(verses: [BibleVerseRecord], title: String, startAt index: Int = 0, rate: Float = 0.50, pitch: Float = 1.0) {
        stop()
        guard !verses.isEmpty else { return }
        configureAudioSession()
        self.versesQueue = verses
        self.currentTitle = title
        self.speechRate = rate
        self.pitch = pitch
        self.currentVerseIndex = min(max(0, index), verses.count - 1)
        self.isPlaying = true
        self.isPaused = false
        speakCurrentVerse()
        updateNowPlaying()
    }

    public func togglePlayPause() {
        if synthesizer.isPaused {
            synthesizer.continueSpeaking()
            isPaused = false
            isPlaying = true
        } else if synthesizer.isSpeaking {
            synthesizer.pauseSpeaking(at: .word)
            isPaused = true
            isPlaying = false
        }
        updateNowPlaying()
    }

    public func updateRate(_ newRate: Float) {
        speechRate = newRate
        if isPlaying && !versesQueue.isEmpty {
            let resumeIndex = currentVerseIndex
            let queue = versesQueue
            let title = currentTitle
            play(verses: queue, title: title, startAt: resumeIndex, rate: newRate, pitch: pitch)
        }
    }

    public func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        versesQueue = []
        isPlaying = false
        isPaused = false
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    private func speakCurrentVerse() {
        guard versesQueue.indices.contains(currentVerseIndex) else {
            stop()
            return
        }
        let verse = versesQueue[currentVerseIndex]
        let utterance = AVSpeechUtterance(string: verse.text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = min(max(speechRate, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)
        utterance.pitchMultiplier = min(max(pitch, 0.75), 1.35)
        utterance.postUtteranceDelay = 0.35
        synthesizer.speak(utterance)
        updateNowPlaying()
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [])
        try? session.setActive(true)
    }

    private func setupRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
            return .success
        }
        center.stopCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.stop() }
            return .success
        }
    }

    private func updateNowPlaying() {
        guard versesQueue.indices.contains(currentVerseIndex) else { return }
        let v = versesQueue[currentVerseIndex]
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: "\(currentTitle) • Verse \(v.verseNumber)",
            MPMediaItemPropertyArtist: "FIRST WORD Offline Audio",
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
    }

    public nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self, self.isPlaying else { return }
            let nextIndex = self.currentVerseIndex + 1
            if self.versesQueue.indices.contains(nextIndex) {
                self.currentVerseIndex = nextIndex
                self.speakCurrentVerse()
            } else {
                self.stop()
            }
        }
    }
}
