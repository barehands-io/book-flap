import SwiftUI
import XCTest
@testable import BookFlap

final class SceneTests: XCTestCase {
    @MainActor
    func testTransitionLockAndInterruptedReveal() throws {
        let book = try BookContentLoader.bundled()
        let model = try makeReader(book, output: TestPlayback())
        model.toggle(reduceMotion: false)
        let first = model.generation
        model.toggle(reduceMotion: false)
        XCTAssertEqual(model.phase, .opening)
        model.select("ig")
        XCTAssertEqual(model.phase, .closed)
        XCTAssertEqual(model.edition.locale.lang, "ig")
        model.toggle(reduceMotion: false)
        model.finish(first)
        XCTAssertEqual(model.phase, .opening)
        model.settle()
        XCTAssertEqual(model.phase, .open)
        model.toggle(reduceMotion: false)
        model.toggle(reduceMotion: false)
        XCTAssertEqual(model.phase, .closing)
        model.settle()
        XCTAssertEqual(model.phase, .closed)
        model.toggle(reduceMotion: true)
        XCTAssertEqual(model.phase, .open)
        model.toggle(reduceMotion: true)
        XCTAssertEqual(model.phase, .closed)
    }

    func testFoldTimingAndAnswerVisibility() {
        let halfway = FlapFrame(phase: .opening, elapsed: 0.4, duration: 0.8)
        XCTAssertLessThan(halfway.angle, 0)
        XCTAssertGreaterThan(halfway.foldOpacity, 0.8)
        XCTAssertEqual(halfway.answerOpacity, 0)
        let reveal = FlapFrame(phase: .opening, elapsed: 0.6, duration: 0.8)
        XCTAssertEqual(reveal.closedOpacity, 0)
        XCTAssertEqual(reveal.answerOpacity, 0.5, accuracy: 0.001)
        let end = FlapFrame(phase: .opening, elapsed: 0.8, duration: 0.8)
        XCTAssertEqual(end.angle, -112, accuracy: 0.001)
        XCTAssertEqual(end.foldOpacity, 0, accuracy: 0.001)
        XCTAssertEqual(end.answerOpacity, 1)
        let closing = FlapFrame(phase: .closing, elapsed: 0.225)
        XCTAssertEqual(closing.answerOpacity, 0)
        XCTAssertEqual(closing.closedOpacity, 0.5, accuracy: 0.001)
    }

    func testSceneCoordinatesAndRotationThresholds() throws {
        let scene = try BookContentLoader.bundled().scene
        let rect = SceneLayout.rect(scene.layout.answerBounds, in: CGSize(width: 1000, height: 500))
        XCTAssertEqual(rect.midX, 695, accuracy: 0.001)
        XCTAssertEqual(rect.midY, 405, accuracy: 0.001)
        XCTAssertEqual(rect.size, CGSize(width: 510, height: 160))
        XCTAssertTrue(SceneLayout(size: CGSize(width: 650, height: 900)).needsRotation)
        XCTAssertFalse(SceneLayout(size: CGSize(width: 768, height: 1024)).needsRotation)
        XCTAssertEqual(SceneLayout(size: CGSize(width: 900, height: 500)).ratio, 2.1)
        XCTAssertEqual(SceneLayout(size: CGSize(width: 900, height: 501)).ratio, 1.95)
    }

    @MainActor
    func testStaticScenes() throws {
        let book = try BookContentLoader.bundled()
        for bold in [false, true] {
            let font = try XCTUnwrap(UIFont(name: BookTheme.fontName(bold: bold), size: 20))
            XCTAssertEqual(font.familyName, "Literata")
        }
        for width: CGFloat in [630, 975] {
            let compact = width == 630
            let height: CGFloat = compact ? 300 : 500
            for (lang, edition) in book.editions {
                for open in [false, true] {
                    let scene = PaintedSceneView(book: book, edition: edition,
                                                 frame: FlapFrame(phase: open ? .open : .closed), compact: compact)
                        .frame(width: width, height: height)
                    let image = try XCTUnwrap(ImageRenderer(content: scene).uiImage)
                    XCTAssertEqual(image.size, CGSize(width: width, height: height))
                    let preview = XCTAttachment(image: image)
                    preview.name = "\(lang)-\(open ? "open" : "closed")-\(Int(width))"
                    preview.lifetime = .keepAlways
                    add(preview)
                }
            }
        }
    }
}
