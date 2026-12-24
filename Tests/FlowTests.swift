import XCTest

@MainActor final class FlowTests: XCTestCase {
    var app: XCUIApplication!
    func open(_ key: String = "isolated") {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["PETAL_PREVIEW"] = key
        app.launch()
    }
    func tap(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[title].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), "Missing \(title)", file: file, line: line)
        button.tap()
    }
    func testFocusThenBreak() {
        open()
        tap("time")
        tap("45m")
        tap("Set timer")
        XCTAssertTrue(app.buttons["time"].label.contains("45"))
        tap("Start focus")
        tap("Pause")
        tap("Resume")
        tap("End session")
        app.alerts.buttons["End session"].tap()
        tap("Set up a break")
        tap("Increase time")
        XCTAssertTrue(app.buttons["time"].label.contains("10"))
        tap("Start break")
        tap("Pause")
        tap("End session")
        app.alerts.buttons["End session"].tap()
        tap("Set up focus")
        XCTAssertTrue(app.buttons["time"].label.contains("45"))
    }
    func testTaskAndTown() {
        open()
        tap("subject")
        tap("New task")
        let name = app.textFields.firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        name.tap()
        name.typeText("History")
        app.buttons["Teal"].tap()
        tap("Save and select")
        XCTAssertTrue(app.buttons["subject"].label.contains("History"))
        tap("Town")
        tap("place-Cafe")
        XCTAssertTrue(app.buttons["Location, Parisian Café"].waitForExistence(timeout: 4))
        tap("Journal")
        tap("Month")
        XCTAssertTrue(app.staticTexts["History"].exists)
    }
    func testShop() {
        open()
        tap("Shop")
        tap("item-lamp")
        tap("Buy")
        tap("Place in My Room · Desk left")
        XCTAssertTrue(app.buttons["70 coins. Open shop"].waitForExistence(timeout: 4))
        tap("Decorate room")
        XCTAssertTrue(app.buttons["Matcha lamp"].exists)
        tap("Save room")
        tap("Edit my character")
        tap("Hair")
        tap("Buns")
        tap("Save character")
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 4))
    }
    func testDailyGoal() {
        open()
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["goal"].exists)
        tap("Journal")
        let set = app.buttons["Set a daily goal"].firstMatch
        XCTAssertTrue(set.waitForExistence(timeout: 5))
        for _ in 0..<4 where !set.isHittable { app.swipeUp() }
        set.tap()
        tap("30m")
        XCTAssertTrue(app.staticTexts["0m of 30m"].waitForExistence(timeout: 4))
        tap("Close")
        let pill = app.buttons["goal"].firstMatch
        XCTAssertTrue(pill.waitForExistence(timeout: 4))
        XCTAssertTrue(pill.label.contains("0m of 30m"))
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "Daily goal"
        shot.lifetime = .keepAlways
        add(shot)
        pill.tap()
        let change = app.buttons["Change goal"].firstMatch
        XCTAssertTrue(change.waitForExistence(timeout: 5))
        for _ in 0..<4 where !change.isHittable { app.swipeUp() }
        change.tap()
        tap("Turn off goal")
        XCTAssertTrue(set.waitForExistence(timeout: 4))
        tap("Close")
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 4))
        XCTAssertFalse(pill.exists)
    }
    func testLandscapeOnPad() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("Requires iPad") }
        open("furnished")
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let horizontal = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            self.app.frame.width > self.app.frame.height
        }, object: app)
        wait(for: [horizontal], timeout: 6)
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Start focus"].isHittable)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "iPad Landscape"
        shot.lifetime = .keepAlways
        add(shot)
        tap("Break")
        tap("Start break")
        tap("Pause")
        XCTAssertTrue(app.buttons["Resume"].isHittable)
    }
    func testBackup() {
        open()
        tap("Settings")
        let save = app.buttons["Save a backup"].firstMatch
        for _ in 0..<6 where !save.isHittable { app.swipeUp() }
        XCTAssertTrue(app.buttons["Restore a backup"].firstMatch.isEnabled)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "Backup"
        shot.lifetime = .keepAlways
        add(shot)
        save.tap()
        // The system save screen names its button differently from one iOS version to the next.
        let confirm = app.buttons.matching(NSPredicate(format: "identifier == 'DOCPicker.actionButton' OR label == 'Save'")).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 30))
    }
    func testAutoFinish() {
        open("finish")
        XCTAssertTrue(app.staticTexts["+2 coins"].waitForExistence(timeout: 8))
        tap("Done")
        tap("Journal")
        XCTAssertTrue(app.staticTexts["1 study session"].exists)
    }
}
