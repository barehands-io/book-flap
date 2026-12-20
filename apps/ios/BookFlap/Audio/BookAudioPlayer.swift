import AVFoundation
import Observation

@MainActor
protocol ClipPlayback: AnyObject {
    func play(_ source: BookContent.AudioSource, language: String,
              completion: @escaping (Bool) -> Void)
    func stop()
}

@MainActor @Observable
final class BookAudioPlayer {
    private let output: ClipPlayback
    private var generation = 0
    private(set) var isReading = false
    private(set) var notice: String?

    init(output: ClipPlayback) {
        self.output = output
    }

    func read(_ edition: BookContent.Edition, open: Bool) {
        play(open ? edition.openAudio : edition.closedAudio, locale: edition.locale)
    }

    func play(_ queue: [BookContent.AudioSource], locale: BookLocale) {
        stop()
        advance(queue[...], language: locale.speechLang ?? locale.lang)
    }

    func stop() {
        generation += 1
        isReading = false
        notice = nil
        output.stop()
    }

    private func advance(_ queue: ArraySlice<BookContent.AudioSource>, language: String) {
        generation += 1
        guard let source = queue.first else {
            isReading = false
            return
        }
        isReading = true
        output.play(source, language: language) { [weak self, token = generation] success in
            guard let self, token == self.generation else { return }
            if !success {
                if case .speech = source, language.split(separator: "-").first == "ig" {
                    self.notice = "An Igbo narration voice is not available on this device."
                } else {
                    self.notice = "Some audio is unavailable."
                }
            }
            self.advance(queue.dropFirst(), language: language)
        }
    }
}

@MainActor
final class DevicePlayback: NSObject, ClipPlayback, AVAudioPlayerDelegate, AVSpeechSynthesizerDelegate {
    private var player: AVAudioPlayer?
    private lazy var speech: AVSpeechSynthesizer = {
        let synthesizer = AVSpeechSynthesizer()
        synthesizer.delegate = self
        return synthesizer
    }()
    private var utterance: AVSpeechUtterance?
    private var completion: ((Bool) -> Void)?

    static func voiceIndex(for language: String, in languages: [String]) -> Int? {
        guard let code = language.split(separator: "-").first else { return nil }
        return languages.firstIndex(of: language)
            ?? languages.firstIndex { $0.split(separator: "-").first == code }
    }

    func play(_ source: BookContent.AudioSource, language: String, completion: @escaping (Bool) -> Void) {
        self.completion = completion
        switch source {
        case .file(let url):
            do {
                let clip = try AVAudioPlayer(contentsOf: url)
                player = clip
                clip.delegate = self
                if !clip.play() { finish(false) }
            } catch {
                finish(false)
            }
        case .speech(let text):
            let voices = AVSpeechSynthesisVoice.speechVoices()
            guard let index = Self.voiceIndex(for: language, in: voices.map(\.language)) else {
                finish(false)
                return
            }
            let line = AVSpeechUtterance(string: text)
            line.voice = voices[index]
            utterance = line
            speech.speak(line)
        case .unavailable:
            finish(false)
        }
    }

    func stop() {
        completion = nil
        player?.stop()
        player = nil
        if utterance != nil {
            utterance = nil
            speech.stopSpeaking(at: .immediate)
        }
    }

    private func finish(_ success: Bool) {
        let callback = completion
        completion = nil
        player = nil
        utterance = nil
        callback?(success)
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            if self.player === player { self.finish(flag) }
        }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        audioPlayerDidFinishPlaying(player, successfully: false)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            if self.utterance === utterance { self.finish(true) }
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            if self.utterance === utterance { self.finish(false) }
        }
    }
}
