import AVFoundation
import XCTest
@testable import BookFlap

@MainActor
final class TestPlayback: ClipPlayback {
    var clips: [BookContent.AudioSource] = []
    var completions: [(Bool) -> Void] = []
    var language = ""
    var stops = 0

    func play(_ source: BookContent.AudioSource, language: String, completion: @escaping (Bool) -> Void) {
        clips.append(source)
        completions.append(completion)
        self.language = language
    }

    func stop() { stops += 1 }
}

extension XCTestCase {
    @MainActor
    func makeReader(_ book: BookContent, output: TestPlayback) throws -> BookReaderModel {
        let suite = UUID().uuidString
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suite))
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: suite) }
        return BookReaderModel(book: book, edition: try XCTUnwrap(book.editions["en"]),
                               output: output, preferences: preferences)
    }
}

final class PlaybackTests: XCTestCase {
    @MainActor
    func testDisablingAutomaticNarrationStopsPlaybackAndOnlyPreventsAutoplay() throws {
        let output = TestPlayback()
        let reader = try makeReader(BookContentLoader.bundled(), output: output)
        let firstClip = try XCTUnwrap(reader.edition.openAudio.first)
        let animal = try XCTUnwrap(reader.edition.soundTargets.first)
        reader.toggle(reduceMotion: false)
        XCTAssertEqual(output.clips, [firstClip])
        let complete = try XCTUnwrap(output.completions.last)
        let transition = reader.generation

        reader.setAutomaticNarration(false)
        complete(true)
        XCTAssertFalse(reader.audio.isReading)
        reader.finish(transition)
        XCTAssertEqual(reader.phase, .open)
        reader.toggle(reduceMotion: true)
        reader.toggle(reduceMotion: true)
        XCTAssertEqual(reader.phase, .open)
        XCTAssertEqual(output.clips, [firstClip])

        reader.playSound(animal)
        XCTAssertEqual(output.clips, [firstClip, animal.source])
        try XCTUnwrap(output.completions.last)(true)
        reader.readOrStop()
        XCTAssertEqual(output.clips, [firstClip, animal.source, firstClip])
        reader.readOrStop()
        XCTAssertFalse(reader.audio.isReading)

        reader.setAutomaticNarration(true)
        XCTAssertFalse(reader.audio.isReading)
        reader.toggle(reduceMotion: true)
        reader.toggle(reduceMotion: true)
        XCTAssertEqual(output.clips, [firstClip, animal.source, firstClip, firstClip])
    }

    @MainActor
    func testAnimalTapReplacesNarrationWithoutClosingOrAdvancing() throws {
        let output = TestPlayback()
        let reader = try makeReader(BookContentLoader.bundled(), output: output)
        for (index, name) in ["pig-oink", "goat-bleat", "duck-quack", "cat-meow", "hen-cluck"].enumerated() {
            reader.go(to: index)
            let animal = try XCTUnwrap(reader.edition.soundTargets.first)
            let count = output.clips.count
            reader.playSound(animal)
            XCTAssertEqual(output.clips.count, count)
            reader.toggle(reduceMotion: true)
            let oldCompletion = try XCTUnwrap(output.completions.last)
            reader.playSound(animal)
            oldCompletion(true)
            output.completions.last?(true)
            XCTAssertEqual(output.clips.count, count + 2)
            guard case .file(let url) = output.clips.last else { return XCTFail("Expected effect") }
            XCTAssertEqual(url.lastPathComponent, "sound-\(name).mp3")
            XCTAssertEqual(reader.phase, .open)
            XCTAssertFalse(reader.audio.isReading)
        }
        reader.select("ig")
        reader.toggle(reduceMotion: true)
        XCTAssertEqual(reader.edition.soundTargets.count, 4)
        for (index, target) in reader.edition.soundTargets.enumerated() {
            reader.playSound(target)
            guard case .file(let url) = output.clips.last else { return XCTFail("Expected effect") }
            XCTAssertEqual(url.lastPathComponent, index == 0 ? "sound-rooster-crow.mp3" : "sound-chicks-cheep.mp3")
        }
    }

    @MainActor
    func testPageChangeCancelsFoldAndAudioAndKeepsLanguage() throws {
        let output = TestPlayback()
        let reader = try makeReader(BookContentLoader.bundled(), output: output)
        reader.select("ig")
        reader.toggle(reduceMotion: false)
        let token = reader.generation
        reader.next(reduceMotion: false)
        reader.finish(token)
        output.completions[0](true)
        XCTAssertEqual(output.clips.count, 1)
        XCTAssertEqual(reader.phase, .closed)
        XCTAssertEqual(reader.edition.locale.lang, "ig")
        XCTAssertEqual(reader.edition.page.id, "tree")
        reader.go(to: 4)
        reader.next(reduceMotion: true)
        XCTAssertEqual(reader.phase, .open)
        XCTAssertEqual(reader.edition.ending.last, "Ọgwụgwụ.")
        reader.next(reduceMotion: true)
        XCTAssertEqual(reader.book.index, 0)
        XCTAssertEqual(reader.phase, .closed)
        XCTAssertFalse(reader.audio.isReading)
    }

    @MainActor
    func testInterruptionDoesNotResumeOrAdvanceQueue() throws {
        let output = TestPlayback()
        let reader = try makeReader(BookContentLoader.bundled(), output: output)
        reader.toggle(reduceMotion: true)
        for type in [AVAudioSession.InterruptionType.began, .ended] {
            reader.handleInterruption(Notification(name: AVAudioSession.interruptionNotification,
                userInfo: [AVAudioSessionInterruptionTypeKey: type.rawValue]))
            XCTAssertFalse(reader.audio.isReading)
        }
        output.completions[0](true)
        XCTAssertEqual(output.clips.count, 1)
        XCTAssertEqual(reader.phase, .open)
    }

    @MainActor
    func testStopAndRestartDuringFoldIgnoreStaleCompletions() throws {
        let book = try BookContentLoader.bundled()
        let output = TestPlayback()
        let reader = try makeReader(book, output: output)
        let english = reader.edition
        XCTAssertTrue(output.clips.isEmpty)
        reader.readOrStop()
        XCTAssertEqual(output.clips, english.closedAudio)
        reader.toggle(reduceMotion: false)
        XCTAssertEqual(output.clips.last, english.openAudio.first)
        output.completions[0](true)
        XCTAssertTrue(reader.audio.isReading)
        reader.readOrStop()
        XCTAssertFalse(reader.audio.isReading)
        reader.readOrStop()
        output.completions[1](true)
        XCTAssertEqual(output.clips.count, 3)
        output.completions[2](true)
        XCTAssertEqual(Array(output.clips.suffix(2)), english.openAudio)
        reader.settle()
        reader.toggle(reduceMotion: false)
        XCTAssertFalse(reader.audio.isReading)
        reader.readOrStop()
        XCTAssertEqual(output.clips.last, english.closedAudio.first)
        let stops = output.stops
        reader.suspend()
        XCTAssertGreaterThan(output.stops, stops)
        output.completions.last?(false)
        XCTAssertNil(reader.audio.notice)
        XCTAssertFalse(reader.audio.isReading)
    }

    @MainActor
    func testLanguageChangeAndMissingVoiceStillPlayEffect() throws {
        let book = try BookContentLoader.bundled()
        let output = TestPlayback()
        let reader = try makeReader(book, output: output)
        reader.toggle(reduceMotion: true)
        reader.select("ig")
        output.completions[0](true)
        XCTAssertEqual(output.clips.count, 1)
        XCTAssertFalse(reader.audio.isReading)
        reader.toggle(reduceMotion: true)
        XCTAssertEqual(output.language, "ig-NG")
        output.completions[1](false)
        XCTAssertNotNil(reader.audio.notice)
        XCTAssertEqual(output.clips.last, reader.edition.openAudio.last)
        output.completions[2](true)
        XCTAssertFalse(reader.audio.isReading)
        XCTAssertNotNil(reader.audio.notice)
        XCTAssertNil(DevicePlayback.voiceIndex(for: "ig-NG", in: ["en-NG", "en-GB"]))
        XCTAssertEqual(DevicePlayback.voiceIndex(for: "ig-NG", in: ["ig", "ig-NG"]), 1)
        XCTAssertEqual(DevicePlayback.voiceIndex(for: "ig-NG", in: ["en-NG", "ig"]), 1)
    }

    @MainActor
    func testDevicePlaysPackagedRevealAndRecoversFromInvalidFile() async throws {
        let book = try BookContentLoader.bundled()
        let english = try XCTUnwrap(book.editions["en"])
        let device = DevicePlayback()
        let finished = expectation(description: "Recorded reveal finished")
        device.play(try XCTUnwrap(english.openAudio.first), language: "en-GB") { success in
            XCTAssertTrue(success)
            finished.fulfill()
        }
        await fulfillment(of: [finished], timeout: 12)
        let audio = BookAudioPlayer(output: device)
        let missing = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let edition = BookContent.Edition(panels: english.panels, locale: english.locale, page: english.page,
                                          closedAudio: [.file(missing)], openAudio: [], soundTargets: [])
        audio.read(edition, open: false)
        XCTAssertFalse(audio.isReading)
        XCTAssertNotNil(audio.notice)
    }
}
