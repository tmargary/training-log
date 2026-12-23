import XCTest

final class TrainingLogUITests: XCTestCase {
    private var app: XCUIApplication!
    private var storeID: String!

    override func setUpWithError() throws {
        continueAfterFailure = false
        storeID = UUID().uuidString
        app = XCUIApplication()
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "en"]
    }

    func testWorkoutSurvivesRelaunchAndFinishesIntoHistory() {
        app.launch()
        let start = app.buttons["start-workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 15))
        start.tap()
        app.buttons["add-exercise"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("machine chest press")
        let exercise = app.buttons["exercise-machine_press"]
        XCTAssertTrue(exercise.waitForExistence(timeout: 5))
        exercise.tap()
        let weight = app.textFields["set-weight"]
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        weight.tap()
        weight.typeText("25")
        let amount = app.textFields["set-amount"]
        amount.tap()
        amount.typeText("8")
        let log = app.buttons["log-set"]
        if !log.isHittable { app.swipeUp() }
        log.tap()
        XCTAssertTrue(app.descendants(matching: .any)["logged-set"].firstMatch.waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        XCTAssertTrue(start.waitForExistence(timeout: 15))
        XCTAssertTrue(start.label.contains("Resume"))
        start.tap()
        XCTAssertTrue(app.descendants(matching: .any)["logged-set"].firstMatch.waitForExistence(timeout: 5))
        finishWorkout()
        app.buttons["completion-done"].tap()
        app.tabBars.buttons["History"].tap()
        let history = app.descendants(matching: .any)["history-session"].firstMatch
        XCTAssertTrue(history.waitForExistence(timeout: 5))
        history.tap()
        let logged = app.descendants(matching: .any)["logged-set"].firstMatch
        XCTAssertTrue(logged.waitForExistence(timeout: 5))
        XCTAssertTrue(logged.label.contains("25"))
        XCTAssertTrue(logged.label.contains("8"))
    }

    func testSwitchLanguageBothDirectionsAndPersist() {
        // Use a persistent initial preference, not an argument-domain override.
        app.launchArguments = ["-ui-test-store-id", storeID]
        app.launch()
        let settings = app.tabBars.buttons["Settings"]
        let armenianSettings = app.tabBars.buttons["Կարգավորումներ"]
        XCTAssertTrue(settings.waitForExistence(timeout: 8) || armenianSettings.waitForExistence(timeout: 3))
        (settings.exists ? settings : armenianSettings).tap()
        let armenian = app.buttons["language-hy"]
        XCTAssertTrue(armenian.waitForExistence(timeout: 5))
        armenian.tap()
        XCTAssertTrue(armenianSettings.waitForExistence(timeout: 5))
        app.tabBars.buttons["Այսօր"].tap()
        XCTAssertTrue(app.navigationBars["Մարզման օրագիր"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        XCTAssertTrue(armenianSettings.waitForExistence(timeout: 10))
        armenianSettings.tap()
        app.buttons["language-en"].tap()
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        app.tabBars.buttons["Today"].tap()
        XCTAssertTrue(app.navigationBars["Training Log"].waitForExistence(timeout: 5))
    }

    func testSuggestedWorkoutPersistsAndBackupControlsAreAvailable() {
        app.launch()
        let suggest = app.buttons["suggest-workout"]
        XCTAssertTrue(suggest.waitForExistence(timeout: 15))
        suggest.tap()
        let begin = app.buttons["start-suggested-workout"]
        XCTAssertTrue(app.navigationBars["Plan workout"].waitForExistence(timeout: 10))
        // The form is lazy: the button does not exist until it is scrolled near the screen.
        for _ in 0..<8 where !(begin.exists && begin.isHittable) { app.swipeUp() }
        XCTAssertTrue(begin.waitForExistence(timeout: 5))
        XCTAssertTrue(begin.isEnabled)
        capture("en-plan")
        begin.tap()
        XCTAssertTrue(app.buttons["add-set"].firstMatch.waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        let resume = app.buttons["start-workout"]
        XCTAssertTrue(resume.waitForExistence(timeout: 15))
        XCTAssertTrue(resume.label.contains("Resume"))
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Data & backups"].tap()
        XCTAssertTrue(app.buttons["import-backup"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["export-backup"].exists)
    }

    func testDashboardAndCompletionWithHistoryInEnglish() throws { try walkSeededScreens(language: "en") }
    func testDashboardAndCompletionWithHistoryInArmenian() throws { try walkSeededScreens(language: "hy") }

    func testEditingHistoryIsDiscardedOrSavedAsAWhole() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.tabBars.buttons["History"].tap()
        let row = app.descendants(matching: .any)["history-session"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        capture("en-history")
        row.tap()

        addSetToFirstExercise(amount: "11")
        capture("en-amend")
        app.buttons["amend-cancel"].tap()
        let discard = app.buttons["Discard changes"].firstMatch
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        discard.tap()
        // The closing sheet still shows the draft, so check history only after it has gone.
        XCTAssertTrue(app.buttons["amend-cancel"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["edit-workout"].exists)
        XCTAssertFalse(loggedSet(containing: "11").exists, "Discarded edits must not reach history")

        addSetToFirstExercise(amount: "12")
        app.buttons["amend-save"].tap()
        XCTAssertTrue(app.buttons["amend-save"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(loggedSet(containing: "12").waitForExistence(timeout: 5))
    }

    func testVitalsAreSavedWithTheWorkout() {
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        XCTAssertTrue(app.buttons["add-exercise"].waitForExistence(timeout: 5))
        capture("en-session-empty")
        let options = app.buttons["workout-options"]
        XCTAssertTrue(options.waitForExistence(timeout: 5))
        options.tap()
        let vitals = app.buttons["workout-vitals"]
        XCTAssertTrue(vitals.waitForExistence(timeout: 5))
        vitals.tap()
        let weight = app.textFields["vitals-weight"]
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        weight.tap()
        weight.typeText("81")
        app.textFields["vitals-sleep"].tap()
        app.textFields["vitals-sleep"].typeText("7")
        app.buttons["vitals-save"].tap()
        XCTAssertTrue(weight.waitForNonExistence(timeout: 5))
        options.tap()
        XCTAssertTrue(vitals.waitForExistence(timeout: 5))
        XCTAssertTrue(vitals.label.contains("81 kg") && vitals.label.contains("7 h"))
    }

    func testDeloadMuscleFilterAndPlates() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        let start = app.buttons["start-workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        let deload = app.buttons["deload-week"]
        XCTAssertTrue(deload.waitForExistence(timeout: 10))
        deload.tap()
        XCTAssertTrue(app.staticTexts["Deload week"].waitForExistence(timeout: 10))
        capture("en-deload")

        start.tap()
        app.buttons["add-set"].firstMatch.tap()
        let plates = app.descendants(matching: .any)["plate-loading"].firstMatch
        XCTAssertTrue(plates.waitForExistence(timeout: 5), "Bench press shows its plates")
        let timer = app.buttons["60 s"]
        XCTAssertTrue(timer.exists)
        let visible = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in plates.frame.maxY < timer.frame.minY }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: 5), .completed, "The rest timer must not cover the next set")
        capture("en-plates")
        app.buttons["minimize-workout"].tap()

        app.tabBars.buttons["Library"].tap()
        XCTAssertTrue(app.buttons["muscle-filter"].waitForExistence(timeout: 5))
        capture("en-library")
        app.buttons["muscle-filter"].tap()
        app.buttons["Calves"].tap()
        XCTAssertTrue(app.buttons["exercise-calf"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["exercise-bench"].exists)
        capture("en-filter")
    }

    func testReachingTheWeeklyGoalIsShownAfterFinishing() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make(earlierThisWeek: 2)
        app.launch()
        let start = app.buttons["start-workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        XCTAssertTrue(weeklyGoal("2/3").waitForExistence(timeout: 10))
        start.tap()
        finishWorkout()
        app.buttons["completion-done"].tap()
        XCTAssertTrue(weeklyGoal("3/3").waitForExistence(timeout: 10))
        capture("en-goal")
    }

    func testControlsMakeRoomWhileScrolling() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        let start = app.buttons["start-workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        capture("en-room-today")
        start.tap()
        let quickRest = app.buttons["60 s"]
        XCTAssertTrue(quickRest.waitForExistence(timeout: 5))
        app.swipeUp()
        let pill = app.buttons["show-rest-timer"]
        XCTAssertTrue(pill.waitForExistence(timeout: 5), "The timer shrinks while scrolling down")
        XCTAssertFalse(quickRest.exists)
        capture("en-room-workout")
        pill.tap()
        XCTAssertTrue(quickRest.waitForExistence(timeout: 5), "Tapping the small timer restores it")
        quickRest.tap()
        app.swipeDown()
        app.swipeUp()
        XCTAssertTrue(pill.waitForExistence(timeout: 5))
        capture("en-room-resting")
        app.swipeDown()
        XCTAssertTrue(app.buttons["+30 s"].waitForExistence(timeout: 5), "Scrolling back restores the timer")
        app.buttons["minimize-workout"].tap()

        app.tabBars.buttons["Library"].tap()
        XCTAssertTrue(app.buttons["exercise-bench"].waitForExistence(timeout: 5))
        capture("en-room-library-top")
        app.swipeUp()
        capture("en-room-library-scrolled")
        app.swipeDown(); app.swipeDown()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 5), "Search returns when pulled down")
        capture("en-room-library-pulled")

        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["history-session"].firstMatch.waitForExistence(timeout: 5))
        capture("en-room-history-top")
        app.swipeUp()
        capture("en-room-history-scrolled")
        app.swipeDown(); app.swipeDown()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 5))
        capture("en-room-history-pulled")
    }

    /// Uses the real Dynamic Island and rest alert, with the app in the background.
    func testLoggingFromTheDynamicIslandAndTheRestAlert() throws {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        let start = app.buttons["start-workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        start.tap()
        let enable = app.buttons["Enable rest alerts"]
        if enable.waitForExistence(timeout: 5) {
            enable.tap()
            let allow = springboard.buttons["Allow"]
            if allow.waitForExistence(timeout: 5) { allow.tap() }
        }
        let addSet = app.buttons["add-set"].firstMatch
        addSet.tap()
        addSet.tap()
        app.buttons["60 s"].tap()

        XCUIDevice.shared.press(.home)
        sleep(1)
        capture("en-island-compact")

        func text(_ text: String) -> XCUIElement {
            springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        }
        let log = springboard.buttons["Log set"].firstMatch
        let alert = text("Rest finished")
        XCTAssertTrue(alert.waitForExistence(timeout: 75), "The rest ends with an alert")
        alert.press(forDuration: 1.2)
        XCTAssertTrue(log.waitForExistence(timeout: 5))
        capture("en-rest-alert-actions")
        log.tap()
        sleep(3)
        capture("en-island-after-alert")

        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.035)).press(forDuration: 1.2)
        XCTAssertTrue(text("7/8 sets").waitForExistence(timeout: 10), "The alert logged a set and started the next rest")
        capture("en-island-expanded")
        log.tap()
        XCTAssertTrue(text("8/8 sets").waitForExistence(timeout: 10), "The Live Activity logged the last set")
        capture("en-island-finished")
        app.activate()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '8/8'")).firstMatch.waitForExistence(timeout: 10))
        capture("en-island-back-in-app")
    }

    func testUnclearImportedSetKeepsItsNoteUntilFilledIn() {
        app.launchEnvironment["UI_TEST_SEED"] = #"{"app":"w26","version":1,"sessions":{"n":{"id":"n","date":"2026-12-01","status":"done","startedAt":1796126400000,"finishedAt":1796130000000,"exercises":[{"ex":"bench","sets":[{"done":true,"w":"20","r":"","source":{"Original entry":"5–6x20kg"}}]}]}}}"#
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.tabBars.buttons["History"].tap()
        app.descendants(matching: .any)["history-session"].firstMatch.tap()
        let set = app.descendants(matching: .any)["logged-set"].firstMatch
        XCTAssertTrue(set.waitForExistence(timeout: 5))
        XCTAssertTrue(set.label.contains("5–6x20kg"))
        capture("en-review-set")
        set.tap()
        let amount = app.textFields["set-amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        capture("en-review-edit")
        amount.tap()
        amount.typeText("6")
        app.buttons["log-set"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'logged-set' AND label CONTAINS '20 kg'")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(set.label.contains("Needs review"))
    }

    func testDailyBackupIsSavedAndRestored() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Data & backups"].tap()
        app.buttons["daily-backups"].tap()
        let backup = app.buttons["daily-backup"].firstMatch
        if !backup.waitForExistence(timeout: 6) { app.navigationBars.buttons.firstMatch.tap(); app.buttons["daily-backups"].tap() }
        XCTAssertTrue(backup.waitForExistence(timeout: 5), "Today's backup was saved by itself")
        capture("en-daily-backups")
        backup.tap()
        let confirm = app.buttons.matching(identifier: "restore-confirm").firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Restored from'")).firstMatch.waitForExistence(timeout: 5))
    }

    /// Uses the system folder picker. A second, empty store stands for the app after it was deleted and installed again.
    func testBackupsInAChosenFolderCanBeRestoredAfterReinstalling() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        chooseBackupFolder()
        capture("en-folder")

        app.launchArguments = ["-ui-test-store-id", UUID().uuidString, "-training.language", "en"]
        app.launchEnvironment["UI_TEST_SEED"] = nil
        app.launch()
        chooseBackupFolder()
        capture("en-folder-reinstalled")
        app.buttons["folder-backup"].firstMatch.tap()
        let confirm = app.buttons.matching(identifier: "restore-confirm").firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Restored from'")).firstMatch.waitForExistence(timeout: 5))
        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.buttons["history-session"].firstMatch.waitForExistence(timeout: 5))
    }

    private func chooseBackupFolder() {
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Data & backups"].tap()
        app.buttons["daily-backups"].tap()
        XCTAssertTrue(app.buttons["choose-backup-folder"].waitForExistence(timeout: 5))
        app.buttons["choose-backup-folder"].tap()
        let browse = app.tabBars["DOC.browsingModeTabBar"].buttons["Browse"]
        XCTAssertTrue(browse.waitForExistence(timeout: 15))
        browse.tap()
        let phone = app.cells.matching(NSPredicate(format: "label CONTAINS 'On My iPhone' OR identifier CONTAINS 'On My iPhone'")).firstMatch
        if phone.waitForExistence(timeout: 4) { phone.tap() }
        let folder = app.cells.matching(NSPredicate(format: "label CONTAINS 'Gym backups' OR identifier CONTAINS 'Gym backups'")).firstMatch
        if folder.waitForExistence(timeout: 4) { folder.tap() }
        let open = app.navigationBars["FullDocumentManagerViewControllerNavigationBar"].buttons["Open"].firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        capture("en-folder-picker")
        // The picker ignores a tap while it is still opening the folder.
        for _ in 0..<3 where open.exists { open.tap(); _ = open.waitForNonExistence(timeout: 4) }
        XCTAssertTrue(app.buttons["folder-backup"].firstMatch.waitForExistence(timeout: 10), "The folder holds a backup")
    }

    func testClosingTheAppMidWorkoutLosesNothing() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        let start = app.buttons["start-workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        start.tap()
        XCTAssertTrue(app.buttons["120 s"].waitForExistence(timeout: 5))
        app.buttons["120 s"].tap()
        app.buttons["add-set"].firstMatch.tap()
        let amount = app.textFields["set-amount"].firstMatch
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        amount.tap()
        amount.typeText("1")
        let typed = amount.value as? String
        XCTAssertEqual(typed, "1", "Typing replaces the suggested value")
        app.terminate()

        app.launch()
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        start.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        XCTAssertEqual(amount.value as? String, typed, "The typed value is still there")
        XCTAssertTrue(app.buttons["+30 s"].waitForExistence(timeout: 5) || app.buttons["show-rest-timer"].exists, "The rest is still running")
        capture("en-reopened")
    }

    func testReturningToTheWorkoutFromEveryTab() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        let bar = app.buttons["current-workout"]
        XCTAssertTrue(bar.waitForExistence(timeout: 20))
        for tab in ["Today", "History", "Library", "Progress", "Settings"] {
            app.tabBars.buttons[tab].tap()
            XCTAssertTrue(bar.waitForExistence(timeout: 5), "The workout is reachable from \(tab)")
            if tab == "History" { capture("en-bar") }
            bar.tap()
            XCTAssertTrue(totals("6/6").waitForExistence(timeout: 5))
            app.buttons["minimize-workout"].tap()
            XCTAssertTrue(app.buttons["minimize-workout"].waitForNonExistence(timeout: 5))
        }
    }

    func testMovingBetweenExercisesAndTheirHistory() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        let exercises = app.buttons.matching(identifier: "workout-exercise")
        XCTAssertTrue(exercises.firstMatch.waitForExistence(timeout: 5))
        capture("en-session-done")
        exercises.element(boundBy: 1).tap()
        app.buttons["add-set"].tap()
        app.buttons["add-set"].tap()
        XCTAssertEqual(app.buttons.matching(identifier: "log-set").count, 1, "Only the current set is open")
        XCTAssertTrue(app.buttons["waiting-set"].exists)
        capture("en-session-set")
        let weight = app.textFields["set-weight"]
        XCTAssertEqual(weight.value as? String, "62.5")
        app.buttons["Increase Weight in kilograms"].tap()
        XCTAssertEqual(weight.value as? String, "65")
        app.buttons["log-set"].tap()
        XCTAssertTrue(totals("7/8").waitForExistence(timeout: 5))
        exercises.element(boundBy: 0).tap()
        let next = app.buttons["advance-workout"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        XCTAssertTrue(next.label.contains("Lat Pulldown"))
        next.tap()
        XCTAssertTrue(exercises.element(boundBy: 1).isSelected)
        let history = app.buttons["exercise-history"]
        for _ in 0..<4 where !(history.exists && history.isHittable) { app.swipeUp() }
        capture("en-session-history")
        history.tap()
        XCTAssertTrue(app.staticTexts["Heaviest set · kg"].waitForExistence(timeout: 5))
        capture("en-exercise-history")
    }

    func testWaistToHeightRatio() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.tabBars.buttons["Progress"].tap()
        app.buttons["Measurements"].firstMatch.tap()
        let height = app.textFields["height"]
        XCTAssertTrue(height.waitForExistence(timeout: 5))
        height.tap()
        height.typeText("172")
        XCTAssertTrue(app.staticTexts["0.500"].waitForExistence(timeout: 5))
        capture("en-waist-height")
    }

    func testSwipeActionsOnHistoryAndSets() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        let start = app.buttons["start-workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        start.tap()
        let sets = app.buttons.matching(identifier: "logged-set")
        XCTAssertTrue(totals("6/6").waitForExistence(timeout: 5))
        sets.firstMatch.swipeLeft()
        XCTAssertTrue(app.buttons["Repeat"].waitForExistence(timeout: 5))
        capture("en-swipe-set")
        app.buttons["Repeat"].tap()
        XCTAssertTrue(totals("7/7").waitForExistence(timeout: 5), "Repeat logs a copy of the set")
        sets.firstMatch.swipeLeft()
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 5))
        app.buttons["Delete"].tap()
        XCTAssertTrue(totals("6/6").waitForExistence(timeout: 5), "Delete removes the set")
        app.buttons["minimize-workout"].tap()

        app.tabBars.buttons["History"].tap()
        let row = app.buttons.matching(identifier: "history-session").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        let deleted = row.label
        row.swipeLeft()
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Edit"].exists && app.buttons["Notes"].exists)
        capture("en-swipe-history")
        app.buttons["Delete"].tap()
        let confirm = app.buttons.matching(identifier: "delete-workout-confirm").firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        XCTAssertEqual(row.label, deleted, "Nothing is deleted before confirming")
        capture("en-swipe-confirm")
        confirm.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in row.exists && row.label != deleted }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 5), .completed, "The workout leaves history")
    }

    func testRestTimerTechniqueAndTrends() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        let start = app.buttons["start-workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        start.tap()
        XCTAssertTrue(app.buttons["60 s"].waitForExistence(timeout: 5))
        app.buttons["60 s"].tap()
        XCTAssertTrue(app.buttons["+30 s"].waitForExistence(timeout: 5))
        capture("en-rest")
        app.buttons["Stop"].tap()
        XCTAssertTrue(app.buttons["60 s"].waitForExistence(timeout: 5))
        app.buttons["minimize-workout"].tap()

        app.tabBars.buttons["Library"].tap()
        let bench = app.buttons["exercise-bench"]
        XCTAssertTrue(bench.waitForExistence(timeout: 5))
        bench.tap()
        let pause = app.buttons["Pause movement"]
        XCTAssertTrue(pause.waitForExistence(timeout: 5), "The technique picture plays by itself")
        pause.tap()
        XCTAssertTrue(app.buttons["Play movement"].waitForExistence(timeout: 5))
        capture("en-technique")

        app.tabBars.buttons["Progress"].tap()
        XCTAssertTrue(app.staticTexts["Weight trend"].waitForExistence(timeout: 10))
        capture("en-progress")
        app.buttons["Body weight"].tap()
        let unusual = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Unusual'")).firstMatch
        XCTAssertTrue(app.navigationBars["Body weight"].waitForExistence(timeout: 5))
        app.swipeUp()
        XCTAssertTrue(unusual.waitForExistence(timeout: 10), "A weigh-in far from its neighbours is flagged")
        capture("en-unusual")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["Measurements"].tap()
        XCTAssertTrue(app.navigationBars["Measurements"].waitForExistence(timeout: 5))
        capture("en-measurements")
    }

    private func addSetToFirstExercise(amount: String) {
        app.buttons["edit-workout"].tap()
        let add = app.buttons["amend-add-set"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["amend-save"].isEnabled)
        add.tap()
        let weight = app.textFields["set-weight"]
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        weight.tap()
        weight.typeText("33")
        app.textFields["set-amount"].tap()
        app.textFields["set-amount"].typeText(amount)
        app.buttons["log-set"].tap()
        XCTAssertTrue(weight.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["amend-save"].isEnabled)
    }

    private func weeklyGoal(_ progress: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Weekly workouts " + progress)).firstMatch
    }

    private func loggedSet(containing amount: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'logged-set' AND label CONTAINS '33' AND label CONTAINS %@", amount)).firstMatch
    }

    private func walkSeededScreens(language: String) throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", language]
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        let resume = app.buttons["start-workout"]
        XCTAssertTrue(resume.waitForExistence(timeout: 20))
        let program = language == "en" ? "This training week" : "Այս մարզման շաբաթը"
        XCTAssertTrue(app.staticTexts[program].waitForExistence(timeout: 10), "Seeded profile enables the program card")
        for page in 1...4 { capture("\(language)-today-\(page)"); app.swipeUp() }
        for _ in 0..<8 where !resume.isHittable { app.swipeDown() }
        resume.tap()
        XCTAssertTrue(app.buttons["add-set"].waitForExistence(timeout: 5))
        capture("\(language)-session")
        finishWorkout()
        let record = language == "en" ? "New personal record" : "Նոր անձնական ռեկորդ"
        XCTAssertTrue(app.staticTexts[record].waitForExistence(timeout: 10))
        let export = app.buttons["export-workout"]
        for page in 1...6 {
            capture("\(language)-completion-\(page)")
            if export.exists && export.isHittable { break }
            app.swipeUp()
        }
        export.tap()
        // The system file exporter follows the simulator language, not the app language.
        let exporterOpened = app.buttons["Save"].waitForExistence(timeout: 30)
        capture("\(language)-export")
        XCTAssertTrue(exporterOpened)
    }

    /// Sets logged out of all sets, as shown in the workout's title.
    private func totals(_ progress: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'workout-totals' AND label CONTAINS %@", progress)).firstMatch
    }

    /// Finishes the open workout and waits for its summary.
    private func finishWorkout() {
        let finish = app.buttons["finish-workout"]
        XCTAssertTrue(finish.waitForExistence(timeout: 5))
        finish.tap()
        // SwiftUI confirmation dialogs can expose nested accessibility buttons for one action.
        let confirmation = app.buttons.matching(identifier: "finish-confirm").firstMatch
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.tap()
        XCTAssertTrue(app.buttons["completion-done"].waitForExistence(timeout: 5))
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
