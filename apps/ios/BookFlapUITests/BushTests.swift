import XCTest

final class BushTests: XCTestCase {
    @MainActor
    private func launchReader(largeText: Bool = false, arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        if largeText {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
        }
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        chooseOption("English", in: app)
        return app
    }

    @MainActor
    private func chooseOption(_ label: String, in app: XCUIApplication) {
        let menu = app.buttons["reader-menu"]
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        menu.tap()
        let option = app.buttons[label]
        XCTAssertTrue(option.waitForExistence(timeout: 3))
        option.tap()
    }

    @MainActor
    func testAutomaticNarrationOptionPersists() {
        let device = XCUIDevice.shared
        let original = device.orientation
        defer { device.orientation = original }
        let option = "Automatic narration"
        let app = launchReader(arguments: ["-bookAutomaticNarration", "YES"])
        chooseOption(option, in: app)
        app.terminate()
        app.launchArguments = []
        app.launch()
        device.orientation = .landscapeLeft

        let flap = app.buttons["flap"]
        let read = app.buttons["Read to me"]
        let stop = app.buttons["Stop reading"]
        XCTAssertTrue(flap.waitForExistence(timeout: 5))
        flap.tap()
        XCTAssertTrue(app.staticTexts["It's a pig!"].waitForExistence(timeout: 3))
        XCTAssertTrue(read.exists)
        read.tap()
        XCTAssertTrue(stop.waitForExistence(timeout: 2))
        stop.tap()
        XCTAssertTrue(read.waitForExistence(timeout: 2))
        chooseOption(option, in: app)
    }

    @MainActor
    private func checkImmersiveLayout(in app: XCUIApplication, revealed: Bool = false, ending: Bool = false,
                                      file: StaticString = #filePath, line: UInt = #line) {
        let artwork = app.descendants(matching: .any).matching(identifier: "book-artwork").firstMatch
        XCTAssertTrue(artwork.waitForExistence(timeout: 3), file: file, line: line)
        let controls = ["page-back", "page-next", "read-aloud", "reader-menu"].map { app.buttons[$0] }
        for control in controls {
            XCTAssertTrue(control.exists, file: file, line: line)
            XCTAssertTrue(app.frame.insetBy(dx: -1, dy: -1).contains(control.frame),
                          "Control outside screen: \(control.identifier)", file: file, line: line)
            XCTAssertGreaterThanOrEqual(control.frame.width, 44, file: file, line: line)
            XCTAssertGreaterThanOrEqual(control.frame.height, 44, file: file, line: line)
        }
        let minimum: CGFloat = app.frame.height <= 500 ? 60 : 84
        for control in controls.prefix(2) {
            XCTAssertGreaterThanOrEqual(control.frame.width, minimum, file: file, line: line)
            XCTAssertGreaterThanOrEqual(control.frame.height, minimum, file: file, line: line)
            XCTAssertLessThanOrEqual(artwork.frame.maxY, control.frame.minY + 1,
                                     "Artwork reaches navigation controls", file: file, line: line)
        }
        for identifier in ["story-question"] + (revealed ? ["story-answer"] : []) + (ending ? ["story-ending"] : []) {
            let text = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
            XCTAssertTrue(text.waitForExistence(timeout: 3), "Missing \(identifier)", file: file, line: line)
            XCTAssertTrue(artwork.frame.insetBy(dx: -1, dy: -1).contains(text.frame),
                          "\(identifier) outside artwork", file: file, line: line)
            for control in controls {
                let overlap = text.frame.intersection(control.frame)
                XCTAssertTrue(overlap.isNull || overlap.width * overlap.height <= 1,
                              "\(identifier) covered by \(control.identifier)", file: file, line: line)
            }
        }
    }

    @MainActor
    func testTapPigKeepsFlapOpen() {
        let original = XCUIDevice.shared.orientation
        defer { XCUIDevice.shared.orientation = original }
        let app = launchReader()
        let animal = app.buttons["animal-sound-0"]
        let flap = app.buttons["flap"]
        XCTAssertFalse(animal.exists)
        flap.tap()
        XCTAssertTrue(animal.waitForExistence(timeout: 3))
        animal.tap()
        XCTAssertEqual(flap.value as? String, "Expanded")
        flap.tap()
        XCTAssertTrue(animal.waitForNonExistence(timeout: 3))
    }

    @MainActor
    func testWholeBook() {
        let device = XCUIDevice.shared
        let original = device.orientation
        defer { device.orientation = original }
        let app = launchReader()
        let next = app.buttons["page-next"]
        let back = app.buttons["page-back"]
        let flap = app.buttons["flap"]
        checkImmersiveLayout(in: app)
        capture("page-1-closed")
        XCTAssertFalse(back.isEnabled)
        flap.tap()
        XCTAssertTrue(app.staticTexts["It's a pig!"].waitForExistence(timeout: 3))
        checkImmersiveLayout(in: app, revealed: true)
        capture("page-1-open")
        next.tap()
        back.tap()
        XCTAssertTrue(app.staticTexts["Is she in the bush?"].exists)
        for (index, answer) in ["It's a goat!", "It's a duck!", "It's a cat!", "We found the hen!"].enumerated() {
            next.tap()
            XCTAssertEqual(flap.value as? String, "Collapsed")
            XCTAssertFalse(app.staticTexts[answer].exists)
            checkImmersiveLayout(in: app)
            capture("page-\(index + 2)-closed")
            if index == 3 { next.tap() } else { flap.tap() }
            XCTAssertTrue(app.staticTexts[answer].waitForExistence(timeout: 3))
            checkImmersiveLayout(in: app, revealed: true, ending: index == 3)
            capture("page-\(index + 2)-open")
        }
        XCTAssertTrue(app.staticTexts["The End."].exists)
        chooseOption("Igbo", in: app)
        XCTAssertFalse(app.staticTexts["The End."].exists)
        flap.tap()
        XCTAssertTrue(app.staticTexts["Ọgwụgwụ."].waitForExistence(timeout: 3))
        checkImmersiveLayout(in: app, revealed: true, ending: true)
        capture("page-5-ig")
        next.tap()
        XCTAssertTrue(app.staticTexts["Ọ nọ n’ime ọhịa ahụ?"].exists)
        chooseOption("English", in: app)
    }

    @MainActor
    func testReadingSheetAndBackground() {
        let device = XCUIDevice.shared
        let original = device.orientation
        defer { device.orientation = original }
        let app = launchReader(largeText: true)
        let flap = app.buttons["flap"]
        XCTAssertEqual(flap.value as? String, "Collapsed")
        let done = app.buttons["Done"]
        chooseOption("Read text", in: app)
        XCTAssertTrue(done.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Is she in the bush?"].exists)
        XCTAssertFalse(app.staticTexts["It's a pig!"].exists)
        done.tap()
        flap.tap()
        XCTAssertTrue(app.staticTexts["It's a pig!"].waitForExistence(timeout: 3))
        XCTAssertEqual(flap.value as? String, "Expanded")
        chooseOption("Read text", in: app)
        XCTAssertTrue(done.waitForExistence(timeout: 3))
        let scroll = app.scrollViews.firstMatch
        XCTAssertTrue(scroll.staticTexts["It's a pig!"].exists)
        capture("large-text")
        if !scroll.staticTexts["Oink! Oink!"].isHittable { scroll.swipeUp() }
        XCTAssertTrue(scroll.staticTexts["Oink! Oink!"].isHittable)
        done.tap()
        let read = app.buttons["Read to me"]
        XCTAssertTrue(read.waitForExistence(timeout: 3))
        XCTAssertEqual(flap.value as? String, "Expanded")
        read.tap()
        XCTAssertTrue(app.buttons["Stop reading"].waitForExistence(timeout: 2))
        device.press(.home)
        app.activate()
        XCTAssertTrue(read.waitForExistence(timeout: 3))
        XCTAssertEqual(flap.value as? String, "Expanded")
    }

    @MainActor
    func testStopAndSavedLanguage() {
        let device = XCUIDevice.shared
        let original = device.orientation
        defer { device.orientation = original }
        let app = launchReader()
        let read = app.buttons["Read to me"]
        let stop = app.buttons["Stop reading"]
        read.tap()
        XCTAssertTrue(stop.waitForExistence(timeout: 2))
        stop.tap()
        XCTAssertTrue(read.waitForExistence(timeout: 2))
        app.buttons["flap"].tap()
        XCTAssertTrue(stop.waitForExistence(timeout: 2))
        chooseOption("Igbo", in: app)
        XCTAssertFalse(stop.exists)
        app.terminate()
        app.launch()
        device.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["Gụọ m akụkọ a"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Ọ bụ ezi!"].exists)
        capture("ig-closed")
        app.buttons["flap"].tap()
        XCTAssertTrue(app.staticTexts["Ọ bụ ezi!"].waitForExistence(timeout: 3))
        capture("ig-open")
        chooseOption("English", in: app)
        XCTAssertTrue(read.waitForExistence(timeout: 2))
    }

    @MainActor
    func testRevealAndClose() throws {
        let device = XCUIDevice.shared
        let original = device.orientation
        defer { device.orientation = original }
        let app = launchReader()
        let flap = app.buttons["flap"]
        XCTAssertTrue(flap.waitForExistence(timeout: 5))
        let answer = app.staticTexts["It's a pig!"]
        XCTAssertFalse(answer.exists)
        checkImmersiveLayout(in: app)
        capture("closed")
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription])
        flap.tap()
        XCTAssertTrue(answer.waitForExistence(timeout: 3))
        checkImmersiveLayout(in: app, revealed: true)
        capture("open")
        flap.tap()
        XCTAssertTrue(answer.waitForNonExistence(timeout: 3))
        XCTAssertTrue(flap.wait(for: \.isEnabled, toEqual: true, timeout: 3))
        flap.tap()
        XCTAssertTrue(answer.waitForExistence(timeout: 3))
        chooseOption("Again", in: app)
        XCTAssertTrue(answer.waitForNonExistence(timeout: 3))
        device.orientation = .portrait
        let portrait = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in app.frame.width < app.frame.height }, object: app
        )
        XCTAssertEqual(XCTWaiter.wait(for: [portrait], timeout: 5), .completed)
        if app.frame.width <= 650 {
            XCTAssertTrue(app.staticTexts["Turn your device sideways"].waitForExistence(timeout: 3))
            XCTAssertFalse(flap.exists)
        } else {
            XCTAssertTrue(flap.isHittable)
            XCTAssertLessThan(flap.frame.maxX, app.frame.width)
        }
        capture("portrait")
    }

    private func capture(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }
}
