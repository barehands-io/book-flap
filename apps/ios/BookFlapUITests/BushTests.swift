import XCTest

final class BushTests: XCTestCase {
    @MainActor
    private func launchReader(largeText: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        if largeText {
            app.launchArguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
        }
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["English"].waitForExistence(timeout: 5))
        app.buttons["English"].tap()
        return app
    }

    @MainActor
    func testWholeBook() {
        let device = XCUIDevice.shared
        let original = device.orientation
        defer { device.orientation = original }
        let app = launchReader()
        let next = app.buttons["Next"]
        let back = app.buttons["Back"]
        let flap = app.buttons["flap"]
        let minimum: CGFloat = app.frame.height <= 500 ? 60 : 84
        for button in [back, next] {
            XCTAssertGreaterThanOrEqual(button.frame.width, minimum)
            XCTAssertGreaterThanOrEqual(button.frame.height, minimum)
        }
        XCTAssertFalse(back.isEnabled)
        next.tap()
        back.tap()
        XCTAssertTrue(app.staticTexts["Is she in the bush?"].exists)
        for (index, answer) in ["It's a goat!", "It's a duck!", "It's a cat!", "We found the hen!"].enumerated() {
            next.tap()
            XCTAssertEqual(flap.value as? String, "Collapsed")
            XCTAssertFalse(app.staticTexts[answer].exists)
            if index == 3 { next.tap() } else { flap.tap() }
            XCTAssertTrue(app.staticTexts[answer].waitForExistence(timeout: 3))
            capture("page-\(index + 2)")
        }
        XCTAssertTrue(app.staticTexts["The End."].exists)
        app.buttons["Igbo"].tap()
        XCTAssertFalse(app.staticTexts["The End."].exists)
        flap.tap()
        XCTAssertTrue(app.staticTexts["Ọgwụgwụ."].waitForExistence(timeout: 3))
        capture("page-5-ig")
        app.buttons["Gụọ ya ọzọ"].tap()
        XCTAssertTrue(app.staticTexts["Ọ nọ n’ime ọhịa ahụ?"].exists)
        app.buttons["English"].tap()
    }

    @MainActor
    func testReadingSheetAndBackground() {
        let device = XCUIDevice.shared
        let original = device.orientation
        defer { device.orientation = original }
        let app = launchReader(largeText: true)
        let flap = app.buttons["flap"]
        XCTAssertEqual(flap.value as? String, "Collapsed")
        let sheet = app.buttons["Read text"]
        let done = app.buttons["Done"]
        sheet.tap()
        XCTAssertTrue(done.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Is she in the bush?"].exists)
        XCTAssertFalse(app.staticTexts["It's a pig!"].exists)
        done.tap()
        flap.tap()
        XCTAssertTrue(app.staticTexts["It's a pig!"].waitForExistence(timeout: 3))
        XCTAssertEqual(flap.value as? String, "Expanded")
        sheet.tap()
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
        app.buttons["Igbo"].tap()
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
        app.buttons["English"].tap()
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
        capture("closed")
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription])
        flap.tap()
        XCTAssertTrue(answer.waitForExistence(timeout: 3))
        capture("open")
        flap.tap()
        XCTAssertTrue(answer.waitForNonExistence(timeout: 3))
        XCTAssertTrue(flap.wait(for: \.isEnabled, toEqual: true, timeout: 3))
        flap.tap()
        XCTAssertTrue(answer.waitForExistence(timeout: 3))
        app.buttons["Again"].tap()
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
