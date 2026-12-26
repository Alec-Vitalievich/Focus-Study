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
    func testSeasonalSets() {
        open()
        tap("Shop")
        tap("sets")
        XCTAssertTrue(app.buttons["sets"].label.contains("Back to the shop"))
        shot("Seasonal sets")
        app.swipeUp()
        shot("Seasonal sets, lower")
    }
    func testStreakGift() {
        open("journal")
        let gift = app.buttons["gift-3"].firstMatch
        XCTAssertTrue(gift.waitForExistence(timeout: 5))
        for _ in 0..<5 where !gift.isHittable { app.swipeUp(velocity: .slow) }
        shot("Streak gift")
        gift.tap()
        XCTAssertTrue(gift.waitForNonExistence(timeout: 5))
        shot("Streak gift opened")
    }
    /// Swipe down from the top to see the Lock Screen while a timer runs.
    func testLockScreenTimer() {
        open()
        tap("Start focus")
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(3)
        shot("Dynamic Island")
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0)).press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.9)))
        sleep(3)
        shot("Lock Screen timer")
        app.activate()
        tap("End session")
        app.alerts.buttons["End session"].tap()
    }
    func testAutomaticBackupChoice() {
        open()
        tap("Settings")
        let choose = app.buttons["autoBackup"].firstMatch
        for _ in 0..<7 where !choose.isHittable { app.swipeUp() }
        shot("Automatic backups")
        choose.tap()
        sleep(4)
        shot("Folder picker")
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
    func shot(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
    /// The screen’s average brightness, from 0 to 1.
    func brightness() throws -> Double {
        let image = try XCTUnwrap(XCUIScreen.main.screenshot().image.cgImage)
        let side = 24
        let context = try XCTUnwrap(CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side,
                                              space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue))
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        let pixels = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        return (0..<side * side).reduce(0.0) { $0 + Double(pixels[$1]) } / Double(side * side * 255)
    }
    func checkDark(_ name: String) throws {
        sleep(1)
        shot(name)
        XCTAssertLessThan(try brightness(), 0.45, name)
    }
    func testDarkMode() throws {
        open()
        tap("Settings")
        XCTAssertTrue(app.buttons["Automatic"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Automatic"].isSelected)
        tap("Dark")
        XCTAssertTrue(app.buttons["Dark"].isSelected)
        // Settings is a sheet, so this also checks that an open sheet changes.
        try checkDark("Dark settings")
        tap("Close")
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 5))
        try checkDark("Dark home")
        tap("Journal")
        XCTAssertTrue(app.buttons["Month"].waitForExistence(timeout: 5))
        try checkDark("Dark journal")
        tap("Close")
        sleep(1)
        tap("Shop")
        XCTAssertTrue(app.buttons["item-lamp"].waitForExistence(timeout: 5))
        try checkDark("Dark shop")
        tap("Clothes")
        try checkDark("Dark clothes")
        tap("Close")
        sleep(1)
        tap("Start focus")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 5))
        try checkDark("Dark timer")
        tap("Settings")
        tap("Light")
        XCTAssertTrue(app.buttons["Light"].isSelected)
        sleep(1)
        shot("Light settings")
        XCTAssertGreaterThan(try brightness(), 0.6)
        tap("Automatic")
        XCTAssertTrue(app.buttons["Automatic"].isSelected)
    }
    func testColoursAndFonts() {
        open()
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 8))
        shot("Rose home")
        tap("Settings")
        for choice in ["theme-Lavender", "Book", "Largest"] {
            let button = app.buttons[choice].firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 5), "Missing \(choice)")
            for _ in 0..<4 where !button.isHittable { app.swipeUp(velocity: .slow) }
            button.tap()
            XCTAssertTrue(button.isSelected, choice)
        }
        shot("Lavender settings")
        for _ in 0..<4 where !app.buttons["Close"].isHittable { app.swipeDown() }
        tap("Close")
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 5))
        shot("Lavender home")
        for page in ["Town", "Shop", "Journal"] {
            tap(page)
            sleep(1)
            shot("Lavender " + page)
            tap("Close")
            sleep(1)
        }
        app.buttons["Break"].firstMatch.tap()
        shot("Lavender break")
    }
    /// A timer that ends while the character is being edited must not throw the changes away.
    func testFinishWhileEditing() {
        open("finishLater")
        tap("Edit my character")
        tap("Hair")
        tap("Buns")
        // The room behind the sheet can’t be read, so wait past the end of the timer.
        sleep(22)
        XCTAssertFalse(app.staticTexts["+2 coins"].exists)
        XCTAssertTrue(app.buttons["Buns"].isSelected)
        tap("Save character")
        XCTAssertTrue(app.staticTexts["+2 coins"].waitForExistence(timeout: 8))
    }
    func testAutoFinish() {
        open("finish")
        XCTAssertTrue(app.staticTexts["+2 coins"].waitForExistence(timeout: 8))
        tap("Done")
        tap("Journal")
        XCTAssertTrue(app.staticTexts["1 study session"].exists)
    }
}
