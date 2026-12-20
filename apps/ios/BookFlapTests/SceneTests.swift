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
        XCTAssertTrue(SceneLayout(size: CGSize(width: 900, height: 500)).compact)
        XCTAssertFalse(SceneLayout(size: CGSize(width: 900, height: 501)).compact)
    }

    func testStoryAndFloatingControlsStaySeparateOnPhonesAndTablets() throws {
        let book = try BookContentLoader.bundled()
        let fixtures: [(CGSize, EdgeInsets)] = [
            (CGSize(width: 740, height: 360), EdgeInsets(top: 0, leading: 20, bottom: 21, trailing: 20)),
            (CGSize(width: 852, height: 393), EdgeInsets(top: 0, leading: 59, bottom: 21, trailing: 59)),
            (CGSize(width: 1194, height: 834), EdgeInsets(top: 24, leading: 0, bottom: 20, trailing: 0)),
            (CGSize(width: 1366, height: 1024), EdgeInsets(top: 24, leading: 0, bottom: 20, trailing: 0)),
            (CGSize(width: 768, height: 1024), EdgeInsets(top: 24, leading: 0, bottom: 20, trailing: 0))
        ]
        for (size, insets) in fixtures {
            let layout = SceneLayout(size: size, safeAreaInsets: insets)
            let screen = CGRect(origin: .zero, size: size)
            let safe = CGRect(x: insets.leading, y: insets.top,
                              width: size.width - insets.leading - insets.trailing,
                              height: size.height - insets.top - insets.bottom)
            XCTAssertFalse(layout.needsRotation)
            XCTAssertTrue(screen.contains(layout.contentFrame), "Story outside \(size)")
            XCTAssertTrue(safe.contains(layout.controlsFrame), "Controls outside safe area at \(size)")
            XCTAssertTrue(safe.contains(layout.menuFrame), "Menu outside safe area at \(size)")
            XCTAssertGreaterThan(layout.contentFrame.width, 0)
            XCTAssertGreaterThan(layout.contentFrame.height, 0)
            XCTAssertLessThanOrEqual(layout.contentFrame.maxY, layout.controlsFrame.minY)
            XCTAssertGreaterThanOrEqual(layout.controlsFrame.height, layout.compact ? 60 : 84)
            XCTAssertGreaterThanOrEqual(layout.menuFrame.width, 44)
            XCTAssertGreaterThanOrEqual(layout.menuFrame.height, 44)
            for page in book.pages {
                let pageLayout = SceneLayout(size: size, safeAreaInsets: insets, storyPageId: page.scene.storyPageId)
                XCTAssertTrue(safe.contains(pageLayout.menuFrame), "Options outside safe area: \(page.scene.id)")
                for bounds in [page.scene.layout.answerBounds,
                               page.scene.layout.closedHotspot, page.scene.layout.openHotspot] {
                    let storyRect = SceneLayout.rect(bounds, in: layout.contentFrame.size)
                        .offsetBy(dx: layout.contentFrame.minX, dy: layout.contentFrame.minY)
                    XCTAssertTrue(layout.contentFrame.contains(storyRect), page.scene.id)
                    XCTAssertLessThanOrEqual(storyRect.maxY, layout.controlsFrame.minY,
                                             "\(page.scene.id) reaches floating controls at \(size)")
                }
            }
        }
    }

    @MainActor
    func testStaticScenes() throws {
        var book = try BookContentLoader.bundled()
        for bold in [false, true] {
            let font = try XCTUnwrap(UIFont(name: BookTheme.fontName(bold: bold), size: 20))
            XCTAssertEqual(font.familyName, "Literata")
        }
        for screen in [CGSize(width: 852, height: 393), CGSize(width: 1194, height: 834)] {
            let layout = SceneLayout(size: screen)
            let size = layout.contentFrame.size
            for index in book.pages.indices {
                book.move(to: index)
                for (lang, edition) in book.editions {
                    for open in [false, true] {
                        let scene = PaintedSceneView(book: book, edition: edition,
                                                     frame: FlapFrame(phase: open ? .open : .closed),
                                                     compact: layout.compact)
                            .frame(width: size.width, height: size.height)
                        let image = try XCTUnwrap(ImageRenderer(content: scene).uiImage)
                        XCTAssertEqual(image.size.width, size.width, accuracy: 1)
                        XCTAssertEqual(image.size.height, size.height, accuracy: 1)
                        let preview = XCTAttachment(image: image)
                        preview.name = "\(book.scene.storyPageId)-\(lang)-\(open ? "open" : "closed")-\(Int(screen.width))"
                        preview.lifetime = .keepAlways
                        add(preview)
                    }
                }
            }
        }
    }
}
