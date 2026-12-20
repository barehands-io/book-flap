import AVFoundation
import Observation

@MainActor @Observable
final class BookReaderModel {
    enum Phase {
        case closed, opening, open, closing

        var moving: Bool { self == .opening || self == .closing }
        var revealsAnswer: Bool { self == .opening || self == .open }
    }

    private(set) var book: BookContent
    let audio: BookAudioPlayer
    private let preferences: UserDefaults
    private static let automaticNarrationKey = "bookAutomaticNarration"
    private(set) var edition: BookContent.Edition
    private(set) var automaticNarration: Bool
    private(set) var phase: Phase = .closed
    private(set) var generation = 0
    private(set) var started = ContinuousClock.now
    nonisolated static let fade = 0.45

    init(book: BookContent, edition: BookContent.Edition, output: ClipPlayback,
         preferences: UserDefaults = .standard) {
        self.book = book
        self.preferences = preferences
        self.audio = BookAudioPlayer(output: output)
        let saved = preferences.string(forKey: "bookLanguage")
        self.edition = saved.flatMap { book.editions[$0] } ?? edition
        self.automaticNarration = preferences.object(forKey: Self.automaticNarrationKey) as? Bool ?? true
    }

    var duration: Double {
        phase == .opening ? Double(book.scene.flap.motion.durationMs) / 1000 : Self.fade
    }

    func toggle(reduceMotion: Bool) {
        guard !phase.moving else { return }
        generation += 1
        started = .now
        phase = phase == .closed ? .opening : .closing
        if phase == .opening && automaticNarration {
            audio.read(edition, open: true)
        } else {
            audio.stop()
        }
        if reduceMotion { settle() }
    }

    func setAutomaticNarration(_ enabled: Bool) {
        guard automaticNarration != enabled else { return }
        automaticNarration = enabled
        preferences.set(enabled, forKey: Self.automaticNarrationKey)
        if !enabled { audio.stop() }
    }

    func playSound(_ target: BookContent.Edition.SoundTarget) {
        guard phase == .open else { return }
        audio.play([target.source], locale: edition.locale)
    }

    func readOrStop() {
        if audio.isReading {
            audio.stop()
        } else {
            audio.read(edition, open: phase.revealsAnswer)
        }
    }

    func suspend() {
        audio.stop()
        settle()
    }

    func handleInterruption(_ notification: Notification) {
        if let type = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
           type == AVAudioSession.InterruptionType.began.rawValue {
            audio.stop()
        }
    }

    func select(_ language: String) {
        guard let next = book.editions[language], language != edition.locale.lang else { return }
        audio.stop()
        preferences.set(language, forKey: "bookLanguage")
        generation += 1
        phase = .closed
        edition = next
    }

    func next(reduceMotion: Bool) {
        if book.isLast && phase == .closed {
            toggle(reduceMotion: reduceMotion)
        } else {
            go(to: book.isLast ? 0 : book.index + 1)
        }
    }

    func go(to index: Int) {
        guard book.pages.indices.contains(index), index != book.index,
              let next = book.pages[index].editions[edition.locale.lang] else { return }
        audio.stop()
        generation += 1
        phase = .closed
        book.move(to: index)
        edition = next
    }

    func settle() {
        guard phase.moving else { return }
        generation += 1
        phase = phase.revealsAnswer ? .open : .closed
    }

    func finish(_ token: Int) {
        guard token == generation else { return }
        settle()
    }
}
