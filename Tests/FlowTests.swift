import XCTest

@MainActor final class FlowTests: XCTestCase {
    var app: XCUIApplication!
    func open(_ key: String = "isolated", phoneText: String? = nil) {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["PETAL_PREVIEW"] = key
        if let phoneText { app.launchArguments += ["-UIPreferredContentSizeCategoryName", phoneText] }
        app.launch()
    }
    func tap(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[title].firstMatch
        for _ in 0..<5 {
            // Stop as soon as it can be touched: a speech bubble only stays for six seconds.
            if button.waitForExistence(timeout: 3) && button.isHittable { break }
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(button.exists, "Missing \(title)", file: file, line: line)
        button.tap()
    }
    /// The first button whose identifier starts like this and can be touched.
    func first(_ start: String) -> XCUIElement? {
        // The room is wider than the screen, and asking whether something off the screen is hittable fails the test.
        let screen = app.frame
        return app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", start)).allElementsBoundByIndex.first {
            // The row of buttons at the top covers what’s behind it.
            $0.frame.midY > 125 && screen.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) && $0.isHittable
        }
    }
    func walk(to place: String, title: String) {
        tap("Town")
        tap("place-" + place)
        let enter = app.buttons["enter"].firstMatch
        // Walking takes a few seconds.
        XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 12))
        XCTAssertTrue(enter.waitForExistence(timeout: 12))
        shot("Town, at " + title)
        enter.tap()
        XCTAssertTrue(app.buttons["Location, " + title].waitForExistence(timeout: 5))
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
        walk(to: "Cafe", title: "Parisian Café")
        tap("Journal")
        tap("Month")
        XCTAssertTrue(app.staticTexts["History"].exists)
    }
    func testShop() {
        open()
        tap("Shop")
        tap("item-lamp")
        XCTAssertTrue(app.buttons["buy"].waitForExistence(timeout: 4))
        sleep(1)
        shot("Preview of the lamp")
        tap("Whole room")
        tap("Closer")
        tap("buy")
        tap("Put in My Room")
        XCTAssertTrue(app.buttons["70 coins. Open shop"].waitForExistence(timeout: 4))
        tap("Decorate room")
        XCTAssertTrue(app.buttons["placed-lamp"].waitForExistence(timeout: 5))
        tap("Save room")
        tap("Edit my character")
        tap("Hair")
        tap("Buns")
        XCTAssertTrue(app.buttons["Buns"].isSelected)
        tap("Save character")
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 4))
    }
    /// Sits somewhere else, then says hello to someone.
    func testSeatsAndPeople() {
        for place in ["Cafe", "Tea", "Library", "Hall"] {
            open(place)
            XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 8))
            sleep(1)
            shot(place)
            guard let seat = first("seat-") else { XCTFail("No free seat in \(place)"); return }
            let name = seat.identifier
            seat.tap()
            XCTAssertTrue(app.buttons[name].waitForNonExistence(timeout: 4))
            if let person = first("person-") {
                // The top of the head: on a small phone the place name can lie over the chin.
                person.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
                XCTAssertTrue(app.buttons["Wave"].waitForExistence(timeout: 3))
                shot(place + ", saying hello")
                // A plain touch: XCTest calls the button covered when the bubble lies over someone’s head.
                app.buttons["Wave"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ENDSWITH 'waves back!'")).firstMatch.waitForExistence(timeout: 3), "Wave was covered in \(place)")
            }
            if let sight = first("sight-") { sight.tap() }
            sleep(1)
            shot(place + ", another seat")
        }
    }
    func testDecorating() {
        open("furnished")
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 8))
        sleep(1)
        shot("Furnished room")
        tap("Decorate room")
        let bed = app.buttons["placed-tatamiBed"].firstMatch
        XCTAssertTrue(bed.waitForExistence(timeout: 5))
        shot("Decorator")
        let before = bed.frame
        let hold = bed.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.7))
        hold.press(forDuration: 0.1, thenDragTo: hold.withOffset(CGVector(dx: 45, dy: 12)))
        sleep(1)
        XCTAssertGreaterThan(bed.frame.midX, before.midX + 25)
        tap("Stars")
        tap("Lilac")
        shot("Decorator, bed moved")
        tap("Flip")
        tap("Save room")
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 5))
        sleep(1)
        shot("Room with the bed moved")
        tap("Decorate room")
        XCTAssertTrue(bed.waitForExistence(timeout: 5))
        XCTAssertGreaterThan(bed.frame.midX, before.midX + 25)
        tap("Walls")
        tap("Sage")
        shot("Decorator, walls")
        tap("Floor")
        tap("floor-checks")
        XCTAssertTrue(app.buttons["floor-checks"].isSelected)
        shot("Decorator, floor")
        tap("Save room")
        sleep(1)
        shot("Room with tiles")
    }
    /// Colours and patterns can be tried on something that isn’t yours yet.
    func testPreviewBeforeBuying() throws {
        open("rich")
        tap("Shop")
        tap("Furniture")
        sleep(1)
        shot("Furniture shop")
        for item in ["sofa", "canopyBed"] {
            tap("item-" + item)
            XCTAssertTrue(app.buttons["buy"].waitForExistence(timeout: 4))
            sleep(1)
            shot("Preview, " + item)
            if item == "sofa" {
                tap("Sage")
                shot("Preview, sofa in sage")
                // The shop behind has a Close button too, and XCTest doesn’t always find the one in front. This touches the cross itself.
                app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 361, dy: 115)).tap()
                XCTAssertTrue(app.buttons["buy"].waitForNonExistence(timeout: 4), "The preview is still open")
            }
        }
        XCTAssertTrue(app.staticTexts["Canopy bed"].exists)
        tap("buy")
        shot("Bought")
        tap("Put in My Room")
        sleep(1)
        shot("Room with the new bed")
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 4))
    }
    /// The timer makes room for the buddy, and tapping the buddy only says hello.
    func testSmallTimerAndHello() {
        open("cosy")
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 8))
        sleep(1)
        shot("Cosy room")
        app.buttons["me"].firstMatch.tap()
        sleep(1)
        shot("Saying hello")
        XCTAssertFalse(app.buttons["Save character"].exists)
        let before = app.buttons["me"].firstMatch.frame.height
        tap("Start focus")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 4))
        sleep(2)
        shot("Focusing")
        XCTAssertGreaterThan(app.buttons["me"].firstMatch.frame.height, before * 1.1)
        app.buttons["me"].firstMatch.tap()
        sleep(1)
        shot("Focusing, hello")
        tap("Pause")
        sleep(1)
        shot("Paused")
        tap("Resume")
        tap("End session")
        app.alerts.buttons["End session"].tap()
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 4))
        sleep(1)
        shot("Back to the big timer")
    }
    func testTreats() {
        open("rich")
        tap("Break")
        tap("treat")
        tap("Find more in the shop")
        shot("Treats")
        tap("item-matcha")
        app.alerts.buttons["Buy"].firstMatch.tap()
        tap("Have it on my breaks")
        tap("Start break")
        sleep(3)
        shot("Matcha break")
        open("resting")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 8))
        sleep(2)
        shot("Onigiri break in the café")
    }
    func testWardrobe() {
        open()
        tap("Edit my character")
        for tab in ["Face", "Eyes", "Hair", "Extras", "Clothes"] {
            tap(tab)
            sleep(1)
            shot("Wardrobe, " + tab)
        }
        tap("Surprise me")
        sleep(1)
        shot("Wardrobe, surprise")
        tap("Save character")
        sleep(1)
        shot("Surprise buddy at home")
    }
    /// The Home Screen icon follows the buddy.
    func testMatchingIcon() {
        open("icon")
        tap("Edit my character")
        tap("Hair")
        tap("Buns")
        tap("Save character")
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let ok = springboard.buttons["OK"].firstMatch
        XCTAssertTrue(ok.waitForExistence(timeout: 8), "iOS says when an icon changes")
        shot("Icon changed")
        ok.tap()
        XCUIDevice.shared.press(.home)
        sleep(2)
        shot("Home Screen")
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
    /// Rounds turn into breaks and back by themselves.
    func testRounds() {
        open("roundBreak")
        XCTAssertTrue(app.buttons["Skip break"].waitForExistence(timeout: 25), "The break didn’t start by itself")
        sleep(1)
        shot("Break between rounds")
        XCTAssertFalse(app.buttons["Start focus"].exists)
        tap("Skip break")
        XCTAssertTrue(app.buttons["Skip break"].waitForNonExistence(timeout: 4))
        sleep(1)
        shot("Second round")
        XCTAssertEqual(app.descendants(matching: .any)["rounds"].firstMatch.label, "Round 2 of 4")
        tap("End session")
        app.alerts.buttons["End session"].tap()
        XCTAssertTrue(app.staticTexts["+50 coins"].waitForExistence(timeout: 5))
        shot("Rounds stopped")
        let next = app.textFields["nextStep"].firstMatch
        XCTAssertEqual(next.value as? String, "Chapter 4, question 7")
        // At the end of the field: a touch in the middle would put the cursor between the words.
        next.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        next.typeText(" and 8")
        XCTAssertEqual(next.value as? String, "Chapter 4, question 7 and 8")
        shot("Next step, typing")
        for _ in 0..<3 where !app.buttons["Done"].firstMatch.isHittable { app.swipeUp() }
        app.keyboards.buttons.matching(NSPredicate(format: "label ==[c] 'done'")).firstMatch.tap()
        sleep(1)
        app.buttons.matching(NSPredicate(format: "label == 'Done'")).allElementsBoundByIndex.last { $0.isHittable }?.tap()
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 5))
        tap("subject")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'question 7 and 8'")).firstMatch.waitForExistence(timeout: 4) ||
                      app.buttons.matching(NSPredicate(format: "label CONTAINS 'question 7 and 8'")).firstMatch.exists)
        shot("Tasks with a next step")
    }
    /// The rounds go on, and say so, while the app is in the background.
    func testRoundsWhileAway() {
        open("quickRounds")
        tap("Settings")
        let toggle = app.switches["Timer notifications"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"].firstMatch
        if allow.waitForExistence(timeout: 6) { allow.tap() }
        // iOS takes a moment to pass the answer on.
        expectation(for: NSPredicate(format: "value == '1'"), evaluatedWith: toggle)
        waitForExpectations(timeout: 8)
        // A reward waits for open settings, so close them.
        tap("Close")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 5))
        XCUIDevice.shared.press(.home)
        func arrives(_ title: String) {
            let words = NSPredicate(format: "label CONTAINS %@", title)
            XCTAssertTrue(springboard.descendants(matching: .any).matching(words).firstMatch.waitForExistence(timeout: 90), "No notification: " + title)
            shot("Notification " + title)
        }
        arrives("Break time!")
        // The Lock Screen timer turns into the break by itself.
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0)).press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.9)))
        sleep(12)
        shot("Lock Screen in the break")
        arrives("Back to it, study buddy")
        arrives("Focus session complete")
        app.activate()
        XCTAssertTrue(app.staticTexts["+4 coins"].waitForExistence(timeout: 10))
        shot("Rounds finished while away")
    }
    /// What Apple’s Shortcuts app runs.
    func testStartStudyingAction() {
        open("shortcut")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 8))
        let time = app.descendants(matching: .any)["time"].firstMatch.label
        XCTAssertTrue(time.contains("39:") || time.contains("40:00"), time)
    }
    func testRoundsMenuAndNote() {
        open("rounds")
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 8))
        sleep(1)
        shot("Home with rounds, goal and exam")
        tap("roundsMenu")
        sleep(1)
        shot("Rounds menu")
        tap("2 rounds")
        XCTAssertTrue(app.buttons["roundsMenu"].label.contains("2"))
        tap("Start focus")
        XCTAssertTrue(app.staticTexts["Start here: Chapter 4, question 7"].waitForExistence(timeout: 4))
        shot("Your buddy says where to start")
    }
    /// A session in the journal can get another task, become shorter or go.
    func testCorrectingASession() {
        open("journal")
        let latest = app.buttons["session"].firstMatch
        tap("session")
        let wheel = app.pickerWheels.firstMatch
        XCTAssertTrue(wheel.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Save changes"].isEnabled)
        shot("Correcting a session")
        wheel.adjust(toPickerWheelValue: "10 minutes")
        app.buttons["sessionTask"].firstMatch.tap()
        tap("Writing")
        tap("Save changes")
        XCTAssertTrue(wheel.waitForNonExistence(timeout: 5))
        XCTAssertTrue(latest.label.contains("Writing") && latest.label.contains("10m"), latest.label)
        shot("Corrected session")
        tap("session")
        tap("Delete session")
        app.alerts.buttons["Delete"].tap()
        XCTAssertTrue(wheel.waitForNonExistence(timeout: 5))
        XCTAssertFalse(latest.exists && latest.label.contains("10m"))
    }
    /// Study without the timer, on a day of its own.
    func testAddingASession() {
        open()
        tap("Journal")
        XCTAssertTrue(app.staticTexts["0 study sessions"].waitForExistence(timeout: 5))
        tap("addSession")
        let wheel = app.pickerWheels.firstMatch
        XCTAssertTrue(wheel.waitForExistence(timeout: 5))
        shot("Adding a session")
        wheel.adjust(toPickerWheelValue: "45 minutes")
        XCTAssertTrue(app.staticTexts["That would end in the future. Start earlier, or make it shorter."].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Add to journal"].isEnabled)
        shot("Session in the future")
        wheel.adjust(toPickerWheelValue: "20 minutes")
        tap("Add to journal")
        XCTAssertTrue(wheel.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["1 study session"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["session"].firstMatch.label.contains("20m"))
        shot("Added session")
        tap("Close")
        XCTAssertTrue(app.buttons["120 coins. Open shop"].waitForExistence(timeout: 5))
    }
    func testReminder() {
        open()
        tap("Settings")
        let toggle = app.switches["Study reminder"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"].firstMatch
        if allow.waitForExistence(timeout: 6) { allow.tap() }
        XCTAssertTrue(app.staticTexts["Only on days you haven’t studied yet. It stops after a week without opening the app."].waitForExistence(timeout: 8))
        XCTAssertEqual(toggle.value as? String, "1")
        shot("Study reminder")
        // Permission is there from now on, so it has to follow every tap.
        for wanted in ["0", "1", "0"] {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
            let done = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", wanted), object: toggle)], timeout: 8)
            shot("Reminder switched to \(wanted)")
            XCTAssertEqual(done, .completed, "PROBE \(wanted) \(toggle.value ?? "") \(toggle.frame)")
        }
    }
    /// Waits for a real one, a few minutes from now.
    func testReminderArrives() {
        open()
        tap("Settings")
        let toggle = app.switches["Study reminder"].firstMatch, board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        let allow = board.buttons["Allow"].firstMatch
        if allow.waitForExistence(timeout: 6) { allow.tap() }
        let picker = app.datePickers["Remind me at"].firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 8))
        shot("Reminder days")
        picker.buttons.firstMatch.tap()
        XCTAssertTrue(app.pickerWheels.element(boundBy: 2).waitForExistence(timeout: 5))
        // Setting the wheels takes a while.
        let due = Date(timeIntervalSinceNow: 240), parts = Calendar.current.dateComponents([.hour, .minute], from: due)
        app.pickerWheels.element(boundBy: 0).adjust(toPickerWheelValue: "\((parts.hour! + 11) % 12 + 1)")
        app.pickerWheels.element(boundBy: 1).adjust(toPickerWheelValue: String(format: "%02d", parts.minute!))
        app.pickerWheels.element(boundBy: 2).adjust(toPickerWheelValue: parts.hour! < 12 ? "AM" : "PM")
        shot("Reminder time")
        XCTAssertLessThan(Date.now, due.addingTimeInterval(-70), "Setting the time took too long")
        XCUIDevice.shared.press(.home)
        let banner = board.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Time to study?'")).firstMatch
        XCTAssertTrue(banner.waitForExistence(timeout: due.timeIntervalSinceNow + 60), "No reminder")
        shot("Reminder arrived")
        banner.tap()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 15))
    }
    /// Pages follow the phone’s text size, and the home screen grows only as far as it fits.
    func testPhoneTextSize() {
        func title() -> CGFloat {
            tap("Journal")
            let words = app.staticTexts["Total focus"].firstMatch
            XCTAssertTrue(words.waitForExistence(timeout: 5))
            return words.frame.height
        }
        open()
        let usual = title()
        app.terminate()
        open("rounds", phoneText: "UICTContentSizeCategoryAccessibilityL")
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 8))
        shot("Large home")
        XCTAssertGreaterThan(title(), usual * 1.3)
        shot("Large journal")
        app.swipeUp()
        shot("Large journal, lower")
        for _ in 0..<4 where !app.buttons["Close"].isHittable { app.swipeDown() }
        tap("Close")
        sleep(1)
        for page in ["time", "subject", "Shop", "Settings"] {
            tap(page)
            sleep(1)
            shot("Large " + page)
            tap("Close")
            sleep(1)
        }
        tap("Start focus")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 5))
        shot("Large timer")
        tap("End session")
        app.alerts.buttons["End session"].tap()
        XCTAssertTrue(app.buttons["Set up a break"].waitForExistence(timeout: 5))
        shot("Large reward")
    }
    func testBackgroundSound() {
        open()
        tap("Settings")
        tap("sound")
        tap("Rain")
        XCTAssertTrue(app.staticTexts["It plays while a timer runs and the app is open, with or without music."].waitForExistence(timeout: 5))
        shot("Rain chosen")
        let volume = app.sliders["Background sound volume"]
        XCTAssertEqual(volume.normalizedSliderPosition, 0.79, accuracy: 0.03)
        volume.adjust(toNormalizedSliderPosition: 0.3)
        XCTAssertEqual(volume.normalizedSliderPosition, 0.3, accuracy: 0.12)
        shot("Quieter rain")
        tap("Close")
        tap("Start focus")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 5))
        tap("Pause")
        tap("Resume")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 5))
    }
    func testExams() {
        open()
        tap("Journal")
        tap("Add a date")
        let add = app.buttons.matching(NSPredicate(format: "label == 'Add a date'")).allElementsBoundByIndex.last { $0.isHittable }
        add?.tap()
        let name = app.textFields["examName"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Biology exam\n")
        shot("New date")
        tap("Save date")
        XCTAssertTrue(app.buttons["exam-Biology exam"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["exam-Biology exam"].label.contains("in 14 days"))
        shot("Dates")
        app.buttons.matching(identifier: "Close").allElementsBoundByIndex.last { $0.isHittable }?.tap()
        sleep(1)
        tap("Close")
        let pill = app.buttons["exam"].firstMatch
        XCTAssertTrue(pill.waitForExistence(timeout: 5))
        XCTAssertTrue(pill.label.contains("in 14 days"))
        shot("Home with an exam")
        pill.tap()
        tap("exam-Biology exam")
        tap("Delete date")
        tap("Close")
        XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 5))
        XCTAssertFalse(pill.exists)
    }
    func testQuietPhone() {
        open()
        tap("Settings")
        tap("quiet")
        XCTAssertTrue(app.buttons["Open Shortcuts"].waitForExistence(timeout: 5))
        shot("A quiet phone")
        app.swipeUp()
        sleep(1)
        shot("A quiet phone, lower")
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
