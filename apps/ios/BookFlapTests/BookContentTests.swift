import AVFoundation
import XCTest
@testable import BookFlap

final class BookContentTests: XCTestCase {
    func testAppBundleResolvesTheBushAndPlayableEnglishFiles() throws {
        let book = try BookContentLoader.bundled()
        XCTAssertEqual(book.scene.storyPageId, "bush")
        let ground = try XCTUnwrap(book.readerGround)
        XCTAssertGreaterThan(ground.width, ground.height)
        let panels = try XCTUnwrap(book.editions["en"]?.panels)
        XCTAssertEqual(panels.closed.width, 1076)
        XCTAssertEqual(panels.closed.height, 532)
        XCTAssertEqual(panels.open.width, 1076)
        XCTAssertEqual(panels.open.height, 702)
        let english = try XCTUnwrap(book.editions["en"])
        XCTAssertEqual(english.page.closed.first, "Where is the hen?")
        let files = try (english.closedAudio + english.openAudio).map { step in
            guard case let .file(url) = step else { throw BookContentLoader.InvalidContent("Expected local audio") }
            XCTAssertGreaterThan(try AVAudioPlayer(contentsOf: url).duration, 0)
            return url.lastPathComponent
        }
        XCTAssertEqual(files, ["narration-bush-question-en.mp3", "narration-bush-reveal-en.mp3", "sound-pig-oink.mp3"])
    }

    func testSceneOrderAndLocalizedCoop() throws {
        let book = try BookContentLoader.bundled()
        XCTAssertEqual(book.pages.map(\.scene.storyPageId), ["bush", "tree", "grass", "basket", "pen"])
        for page in book.pages {
            let en = try XCTUnwrap(page.editions["en"])
            let ig = try XCTUnwrap(page.editions["ig"])
            XCTAssertEqual(en.page.id, page.scene.storyPageId)
            XCTAssertEqual(ig.page.id, page.scene.storyPageId)
            XCTAssertEqual(en.panels.open === ig.panels.open, page.scene.storyPageId != "pen")
        }
    }

    func testIgboUsesItsOwnFallbackAndSharedEffectWithoutDialogue() throws {
        let book = try BookContentLoader.bundled()
        let igbo = try XCTUnwrap(book.editions["ig"])
        let effect = try XCTUnwrap(book.editions["en"]?.openAudio.last)
        XCTAssertEqual(igbo.closedAudio, [.speech(igbo.page.closed.joined(separator: " "))])
        XCTAssertEqual(igbo.openAudio, [.speech(igbo.page.open.joined(separator: " ")), effect])
    }

    private func fixture() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let source = try XCTUnwrap(Bundle.main.url(forResource: "BookContent", withExtension: nil))
        try FileManager.default.copyItem(at: source, to: root)
        addTeardownBlock { try FileManager.default.removeItem(at: root) }
        return root
    }

    func testMissingRequiredPanelIsReported() throws {
        let root = try fixture()
        try FileManager.default.removeItem(at: root.appendingPathComponent("images/scene-bush-morning-panels.jpg"))
        XCTAssertThrowsError(try BookContentLoader(root: root).load()) { error in
            XCTAssertTrue(error.localizedDescription.contains("scene-bush-morning-panels"))
        }
    }

    func testRejectsOutOfBoundsCropAndHotspot() throws {
        let root = try fixture()
        let file = root.appendingPathComponent("scenes/scene-bush-morning.json")
        let data = try Data(contentsOf: file)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        for key in ["layout", "rendering"] {
            var scene = json
            var section = try XCTUnwrap(json[key] as? [String: Any])
            if key == "layout" {
                section["closedHotspot"] = [0.9, 0, 0.5, 1]
            } else {
                var panels = try XCTUnwrap(section["panels"] as? [String: Any])
                panels["open"] = [0, 0, 1109, 10]
                section["panels"] = panels
            }
            scene[key] = section
            try JSONSerialization.data(withJSONObject: scene).write(to: file)
            XCTAssertThrowsError(try BookContentLoader(root: root).load()) { error in
                XCTAssertTrue(error.localizedDescription.contains(key == "layout" ? "geometry" : "crop"))
            }
        }
    }
}
