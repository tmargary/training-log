import XCTest

final class TrainingLogUITests: XCTestCase {
    private var app: XCUIApplication!
    private var storeID: String!

    private static var isWarm = false

    /// The first launch after an installation can fail or miss its launch arguments, so it is spent before the first test.
    private func warmUp() {
        guard !Self.isWarm else { return }
        Self.isWarm = true
        let options = XCTExpectedFailure.Options()
        options.isStrict = false
        XCTExpectFailure("The first launch may fail", options: options) {
            app.launch()
            app.terminate()
        }
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
        storeID = UUID().uuidString
        app = XCUIApplication()
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "en"]
        warmUp()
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

    func testPlanningTheWeekAndStartingItsFirstDay() {
        app.launch()
        let plan = app.buttons["plan-ahead"]
        XCTAssertTrue(plan.waitForExistence(timeout: 15))
        plan.tap()
        let fill = app.buttons["plan-week"]
        XCTAssertTrue(fill.waitForExistence(timeout: 5))
        fill.tap()
        let day = app.buttons["planned-day"].firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 20))
        capture("en-plan-ahead")
        day.tap()
        XCTAssertTrue(app.descendants(matching: .any)["focus-upper"].firstMatch.waitForExistence(timeout: 5))
        capture("en-planned-day")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(fill.waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let start = app.buttons["start-planned-workout"].firstMatch
        XCTAssertTrue(start.waitForExistence(timeout: 5), "Today shows what was planned for it")
        for _ in 0..<3 where !start.isHittable { app.swipeUp() }
        capture("en-planned-today")
        start.tap()
        XCTAssertTrue(app.buttons["minimize-workout"].waitForExistence(timeout: 10))
    }

    func testAnAIPlansTheWeekAndOneDay() throws {
        let day = { (offset: Int) in
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd"
            return formatter.string(from: Calendar.current.date(byAdding: .day, value: offset, to: Date())!)
        }
        let bench = #""exercises":[{"name":"Barbell Bench Press","sets":4,"reps":6}]"#
        app.launchEnvironment["UI_TEST_AI"] = "1"
        app.launchEnvironment["UI_TEST_IMPORT"] = #"{"amoor":1,"days":[{"day":"\#(day(8))",\#(bench)},{"day":"\#(day(9))",\#(bench)}]}"#
        app.launch()
        let plan = app.buttons["plan-ahead"]
        XCTAssertTrue(plan.waitForExistence(timeout: 15))
        plan.tap()

        // Another AI's answer fills the days it names.
        let other = app.buttons["Other AI"]
        XCTAssertTrue(other.waitForExistence(timeout: 5))
        other.tap()
        let paste = app.buttons["paste-session"]
        scroll(to: paste)
        capture("en-plan-ahead-other-ai")
        paste.tap()
        let planned = app.buttons.matching(identifier: "planned-day")
        scroll(to: planned.element(boundBy: 1))
        XCTAssertTrue(planned.element(boundBy: 1).exists)
        for _ in 0..<4 where !app.buttons["Apple AI"].exists || !app.buttons["Apple AI"].isHittable { app.swipeDown() }

        // Apple's model fills what the coming week needs.
        app.buttons["Apple AI"].tap()
        app.buttons["create-with-ai"].tap()
        XCTAssertTrue(waitUntil { !self.app.buttons["create-with-ai"].isEnabled && self.app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'These 7 days'")).firstMatch.exists })
        capture("en-plan-ahead-apple-ai")
        scroll(to: planned.firstMatch)
        planned.firstMatch.tap()

        // And a single day.
        let ai = app.buttons["Apple AI"]
        XCTAssertTrue(app.buttons["start-planned-workout"].firstMatch.waitForExistence(timeout: 10))
        capture("en-planned-day-top")
        // Below the screen, where the list has not made it yet.
        scroll(to: ai)
        ai.tap()
        let create = app.buttons["create-with-ai"]
        scroll(to: create)
        create.tap()
        XCTAssertTrue(app.staticTexts["ai-reason"].waitForExistence(timeout: 20))
        capture("en-planned-day-ai")
    }

    func testGainingWeightShowsThePaceAndTheGuide() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make(goal: "Քաշի ավելացում")
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        let guide = app.buttons["gain-guide"].firstMatch
        for _ in 0..<8 where !(guide.exists && guide.isHittable) { app.swipeUp() }
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Too slow'")).firstMatch.exists)
        capture("en-gaining-weight")
        guide.tap()
        XCTAssertTrue(app.navigationBars["How to build up"].waitForExistence(timeout: 5))
        capture("en-gain-guide")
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
        XCTAssertTrue(app.navigationBars["Ամուր"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        XCTAssertTrue(armenianSettings.waitForExistence(timeout: 10))
        armenianSettings.tap()
        app.buttons["language-en"].tap()
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        app.tabBars.buttons["Today"].tap()
        XCTAssertTrue(app.navigationBars["Amoor"].waitForExistence(timeout: 5))
    }

    func testSuggestedWorkoutPersistsAndBackupControlsAreAvailable() {
        app.launch()
        let suggest = app.buttons["suggest-workout"]
        XCTAssertTrue(suggest.waitForExistence(timeout: 15))
        suggest.tap()
        XCTAssertTrue(app.navigationBars["Today’s workout"].waitForExistence(timeout: 10))
        let begin = app.buttons["start-suggested-workout"]
        XCTAssertTrue(begin.waitForExistence(timeout: 10))
        XCTAssertTrue(begin.isHittable, "Start is in view without scrolling")
        capture("en-plan")
        XCTAssertLessThanOrEqual(begin.frame.maxY, app.tabBars.buttons["Today"].frame.minY + 1, "Start is above the tab bar")
        app.swipeUp()
        XCTAssertTrue(waitUntil { begin.isHittable }, "Start stays in view while scrolling")
        capture("en-plan-start-scrolled")
        // The button belongs to the page and leaves with it.
        app.navigationBars["Today’s workout"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(suggest.waitForExistence(timeout: 10))
        XCTAssertTrue(waitUntil { self.app.buttons.matching(identifier: "start-suggested-workout").count == 1 }, "Only the card's button is left")
        suggest.tap()
        XCTAssertTrue(app.navigationBars["Today’s workout"].waitForExistence(timeout: 10))
        XCTAssertTrue(waitUntil { begin.isHittable })
        // The exercises are below the choices.
        let first = app.buttons["planned-exercise"].firstMatch
        let remove = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Remove '")).firstMatch
        for _ in 0..<4 where !(remove.exists && remove.isHittable) { app.swipeUp() }
        capture("en-plan-exercises")
        let removed = first.label
        remove.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in first.exists && first.label != removed }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 5), .completed, "A removed exercise leaves the plan")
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
    func testStartAndHistoryInArmenian() throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "hy"]
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        finishWorkout()
        app.buttons["completion-done"].tap()
        XCTAssertTrue(app.buttons["start-suggested-workout"].waitForExistence(timeout: 10))
        capture("hy-start-card")
        app.buttons["suggest-workout"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["sore-muscles"].firstMatch.waitForExistence(timeout: 5))
        capture("hy-plan")
        app.tabBars.buttons["Պատմություն"].tap()
        XCTAssertTrue(app.buttons["history-session"].firstMatch.waitForExistence(timeout: 5))
        capture("hy-history")
        app.buttons["history-session"].firstMatch.tap()
        XCTAssertTrue(app.buttons["edit-workout"].waitForExistence(timeout: 5))
        capture("hy-history-detail")
    }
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
        XCTAssertTrue(setTotal(6).exists, "Discarded edits must not reach history")
        scroll(to: app.descendants(matching: .any).matching(identifier: "logged-set").element(boundBy: 3))
        XCTAssertFalse(loggedSet(containing: "11").exists, "Discarded edits must not reach history")

        addSetToFirstExercise(amount: "12")
        app.buttons["amend-save"].tap()
        XCTAssertTrue(app.buttons["amend-save"].waitForNonExistence(timeout: 5))
        scroll(to: loggedSet(containing: "12"))
        XCTAssertTrue(loggedSet(containing: "12").exists)
        for _ in 0..<4 where !setTotal(7).exists { app.swipeDown() }
        XCTAssertTrue(setTotal(7).exists)
    }

    /// The number of sets at the top of a finished workout.
    private func setTotal(_ count: Int) -> XCUIElement { app.descendants(matching: .any)["\(count), Sets"].firstMatch }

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
        vitals.tap()
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        XCTAssertEqual(weight.value as? String, "81")
        XCTAssertEqual(app.textFields["vitals-sleep"].value as? String, "7")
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
        let timer = app.buttons["rest-timer"]
        XCTAssertTrue(timer.exists)
        let visible = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in plates.frame.maxY < timer.frame.minY }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: 5), .completed, "The rest timer must not cover the next set")
        capture("en-plates")
        app.buttons["minimize-workout"].tap()

        app.tabBars.buttons["Library"].tap()
        let front = app.descendants(matching: .any)["body-front"].firstMatch
        XCTAssertTrue(front.waitForExistence(timeout: 5))
        capture("en-library")
        tapChest(front)
        XCTAssertTrue(app.buttons["chosen-muscle"].waitForExistence(timeout: 5))
        capture("en-library-filtered")
        let bench = app.buttons["exercise-bench"]
        scroll(to: bench)
        XCTAssertTrue(bench.exists)
        XCTAssertFalse(app.buttons["exercise-calf"].exists)
        capture("en-filter")
    }

    func testChoosingWhatToTrainAndWhoBuildsIt() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launchEnvironment["UI_TEST_AI"] = "1"
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        finishWorkout()
        app.buttons["completion-done"].tap()
        XCTAssertTrue(app.buttons["suggest-workout"].waitForExistence(timeout: 10))
        app.buttons["suggest-workout"].tap()
        let upper = app.buttons["focus-upper"]
        XCTAssertTrue(upper.waitForExistence(timeout: 10))
        scroll(to: upper)
        upper.tap()
        XCTAssertTrue(app.staticTexts["chosen-focus"].waitForExistence(timeout: 5))
        capture("en-focus")
        let ai = app.buttons["Apple AI"]
        scroll(to: ai)
        ai.tap()
        let create = app.buttons["create-with-ai"]
        scroll(to: create)
        create.tap()
        XCTAssertTrue(app.staticTexts["ai-reason"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["planned-exercise"].firstMatch.waitForExistence(timeout: 5))
        capture("en-ai-plan")
    }

    func testAnImportedSessionCanBeStarted() throws {
        app.launchEnvironment["UI_TEST_IMPORT"] = #"{"amoor":1,"title":"Imported","exercises":[{"name":"Barbell Bench Press","sets":2,"reps":8,"weightKg":40}]}"#
        app.launch()
        XCTAssertTrue(app.buttons["suggest-workout"].firstMatch.waitForExistence(timeout: 20))
        app.buttons["suggest-workout"].firstMatch.tap()
        let other = app.buttons["Other AI"]
        XCTAssertTrue(other.waitForExistence(timeout: 10))
        scroll(to: other)
        other.tap()
        let pick = app.buttons["paste-session"]
        XCTAssertTrue(pick.waitForExistence(timeout: 10))
        scroll(to: pick)
        pick.tap()
        XCTAssertTrue(waitUntil { self.app.buttons.matching(identifier: "planned-exercise").count == 1 }, "The imported workout is shown")
        capture("en-imported")
        app.buttons["start-suggested-workout"].firstMatch.tap()
        XCTAssertTrue(app.buttons["workout-exercise"].firstMatch.waitForExistence(timeout: 10), "The imported session is running")
    }

    func testChoosingMusclesOnTheBodyFiltersTheLibrary() {
        app.launch()
        openTab(2)
        let front = app.descendants(matching: .any)["body-front"].firstMatch, chosen = app.buttons["chosen-muscle"]
        XCTAssertTrue(front.waitForExistence(timeout: 15))
        capture("en-library-body")
        tapChest(front)
        XCTAssertTrue(chosen.waitForExistence(timeout: 5))
        XCTAssertEqual(chosen.label, "Chest")
        capture("en-library-chest")
        front.coordinate(withNormalizedOffset: CGVector(dx: 0.42, dy: 0.58)).tap()
        XCTAssertTrue(waitUntil { chosen.label.hasPrefix("Chest, ") }, "A second muscle is added to the first")
        capture("en-library-two-muscles")
        chosen.tap()
        XCTAssertTrue(chosen.waitForNonExistence(timeout: 5))
        let search = app.searchFields.firstMatch
        search.tap()
        search.typeText("squat")
        XCTAssertTrue(front.waitForNonExistence(timeout: 5), "Results take the place of the body")
    }

    func testTheLibraryStaysInPlaceAndARoutineStartsFromItsPage() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        finishWorkout()
        app.buttons["completion-done"].tap()
        openTab(2)
        let panes = app.segmentedControls.firstMatch
        XCTAssertTrue(panes.waitForExistence(timeout: 15))
        let top = panes.frame.minY
        panes.buttons.element(boundBy: 1).tap()
        let routine = app.buttons["open-routine"].firstMatch
        XCTAssertTrue(routine.waitForExistence(timeout: 10))
        XCTAssertEqual(panes.frame.minY, top, accuracy: 1, "The switch does not move under the finger")
        capture("en-library-routines")
        routine.tap()
        XCTAssertTrue(app.buttons["planned-exercise"].firstMatch.waitForExistence(timeout: 5))
        capture("en-library-routine")
        app.buttons["start-routine"].firstMatch.tap()
        XCTAssertTrue(app.buttons["minimize-workout"].waitForExistence(timeout: 10))
    }

    func testStretchingIsPlannedStartedAndKeptApart() throws { try checkStretching("en") }
    func testStretchingInArmenianWithLargeText() throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "hy", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        try checkStretching("hy-large")
    }

    private func checkStretching(_ prefix: String) throws {
        app.launchEnvironment["UI_TEST_AI"] = "1"
        app.launch()
        let suggestion = app.buttons["suggest-workout"].firstMatch
        XCTAssertTrue(suggestion.waitForExistence(timeout: 20))
        scroll(to: suggestion)
        suggestion.tap()
        let stretching = app.buttons["focus-stretching"]
        XCTAssertTrue(stretching.waitForExistence(timeout: 10))
        scroll(to: stretching)
        stretching.tap()
        XCTAssertTrue(waitUntil { stretching.isSelected })
        capture("\(prefix)-stretching-choice")
        let exercise = app.buttons["planned-exercise"].firstMatch
        scroll(to: exercise)
        XCTAssertTrue(waitUntil { exercise.label.contains("30") })
        capture("\(prefix)-stretching-plan")
        app.buttons["start-suggested-workout"].firstMatch.tap()
        XCTAssertTrue(app.buttons["minimize-workout"].waitForExistence(timeout: 10))
        capture("\(prefix)-stretching-session")
        let log = app.buttons["log-set"].firstMatch
        centre(log)
        log.tap()
        XCTAssertTrue(waitUntil { self.app.buttons["finish-workout"].isEnabled })
        finishWorkout()
        capture("\(prefix)-stretching-finished")
        app.buttons["completion-done"].tap()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 10))
        XCTAssertTrue(waitUntil { self.app.tabBars.buttons.element(boundBy: 4).exists }, "The tab bar is back, although it shrank on the plan's page")

        // A routine of stretches, which takes its name and its length from the choice.
        openTab(2)
        let panes = app.segmentedControls.firstMatch
        XCTAssertTrue(panes.waitForExistence(timeout: 15))
        panes.buttons.element(boundBy: 1).tap()
        app.buttons["new-routine"].tap()
        let save = app.buttons["save-routine"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        scroll(to: stretching)
        stretching.tap()
        XCTAssertTrue(waitUntil { stretching.isSelected && save.isEnabled })
        capture("\(prefix)-stretching-routine")
        save.tap()
        let routine = app.buttons["open-routine"].firstMatch
        XCTAssertTrue(waitUntil { routine.exists && routine.label.contains(prefix == "en" ? "Stretching" : "Ձգումներ") })
        routine.tap()
        XCTAssertTrue(app.buttons["planned-exercise"].firstMatch.waitForExistence(timeout: 10))
        capture("\(prefix)-stretching-routine-page")
        openTab(1)
        let entry = app.staticTexts[prefix == "en" ? "Stretching" : "Ձգումներ"].firstMatch
        scroll(to: entry)
        XCTAssertTrue(entry.waitForExistence(timeout: 10))
        capture("\(prefix)-stretching-history")
    }

    func testARoutineIsMadeWithEachCreator() throws {
        app.launchEnvironment["UI_TEST_AI"] = "1"
        app.launchEnvironment["UI_TEST_IMPORT"] = #"{"amoor":1,"title":"Push day","exercises":[{"name":"Barbell Bench Press","sets":4,"reps":6}]}"#
        app.launch()
        openTab(2)
        let panes = app.segmentedControls.firstMatch
        XCTAssertTrue(panes.waitForExistence(timeout: 15))
        panes.buttons.element(boundBy: 1).tap()

        // Apple's model, and a name after what it trains.
        app.buttons["new-routine"].tap()
        let save = app.buttons["save-routine"]
        XCTAssertTrue(waitUntil { save.exists && save.isEnabled }, "The algorithm fills it at once")
        capture("en-routine-new")
        app.buttons["focus-upper"].tap()
        let apple = app.buttons["Apple AI"]
        scroll(to: apple)
        apple.tap()
        let create = app.buttons["create-with-ai"]
        scroll(to: create)
        create.tap()
        XCTAssertTrue(app.staticTexts["ai-reason"].waitForExistence(timeout: 20))
        capture("en-routine-apple-ai")
        XCTAssertTrue(waitUntil { save.isEnabled })
        save.tap()
        let routines = app.buttons.matching(identifier: "open-routine")
        XCTAssertTrue(waitUntil { routines.count == 1 && routines.firstMatch.label.contains("Upper body") })

        // Another AI's answer brings its own name.
        app.buttons["new-routine"].tap()
        let other = app.buttons["Other AI"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        scroll(to: other)
        other.tap()
        let paste = app.buttons["paste-session"]
        scroll(to: paste)
        paste.tap()
        capture("en-routine-other-ai")
        XCTAssertTrue(waitUntil { save.isEnabled })
        save.tap()
        XCTAssertTrue(waitUntil { routines.count == 2 && routines.firstMatch.label.contains("Push day") })
        capture("en-routines-own")

        // It can be renamed, started and deleted.
        routines.firstMatch.tap()
        app.buttons["edit-routine"].tap()
        let name = app.textFields["routine-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText(" A\n")
        save.tap()
        XCTAssertTrue(app.navigationBars["Push day A"].waitForExistence(timeout: 10))
        capture("en-routine-own-page")
        let delete = app.buttons["delete-routine"]
        scroll(to: delete)
        delete.tap()
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertTrue(waitUntil { routines.count == 1 })
        app.buttons["start-routine"].firstMatch.tap()
        XCTAssertTrue(app.buttons["minimize-workout"].waitForExistence(timeout: 10))
    }

    func testTrainingFrequencyShowsTheDaysOfEachMuscle() throws { try checkTrainingFrequency("en") }
    func testTrainingFrequencyInArmenianWithLargeText() throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "hy", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        try checkTrainingFrequency("hy-large")
    }
    func testTrainingFrequencyInArmenian() throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "hy"]
        try checkTrainingFrequency("hy")
    }

    private func checkTrainingFrequency(_ name: String) throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make(earlierThisWeek: 2)
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        let link = app.buttons["training-frequency"]
        scroll(to: link)
        link.tap()
        // Shoulders were trained on each of the two days before and assist in today's workout.
        let shoulders = app.buttons["frequency-shoulders"]
        XCTAssertTrue(shoulders.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual((shoulders.value as? String ?? "").components(separatedBy: ": ").count - 1, 3, "\(shoulders.value ?? "")")
        capture(name + "-frequency")
        shoulders.tap()
        XCTAssertTrue(app.buttons["muscle-work"].firstMatch.waitForExistence(timeout: 5))
        capture(name + "-frequency-muscle")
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
        let quickRest = app.buttons["60 s"], timer = app.buttons["rest-timer"], more = app.buttons["+30 s"]
        XCTAssertTrue(timer.waitForExistence(timeout: 5))
        XCTAssertFalse(quickRest.exists, "Only the small timer floats over the sets")
        capture("en-room-workout")
        timer.tap()
        XCTAssertTrue(quickRest.waitForExistence(timeout: 5), "A tap opens the quick rests")
        capture("en-room-quick-rests")
        quickRest.tap()
        XCTAssertTrue(quickRest.waitForNonExistence(timeout: 5), "It closes with the choice")
        XCTAssertTrue(waitUntil { timer.label.contains("0:5") }, "The rest runs: \(timer.label)")
        XCTAssertGreaterThan(timer.frame.height, 48, "The time can be read from afar")
        XCTAssertLessThan(timer.frame.width, app.frame.width / 2, "Resting leaves the sets free")
        XCTAssertGreaterThan(timer.frame.midX, app.frame.midX, "It is in the right corner")
        capture("en-room-resting")
        timer.tap()
        XCTAssertTrue(more.waitForExistence(timeout: 5))
        more.tap()
        XCTAssertTrue(waitUntil { timer.label.contains("1:") }, "30 seconds more: \(timer.label)")
        capture("en-room-timer-open")
        XCTAssertTrue(more.waitForNonExistence(timeout: 45), "It closes by itself")
        app.buttons["minimize-workout"].tap()

        app.tabBars.buttons["Library"].tap()
        XCTAssertTrue(app.buttons["recent-exercise-db_ohp"].waitForExistence(timeout: 5), "The latest exercises come first")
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
        app.buttons["rest-timer"].tap()
        let enable = app.buttons["Enable rest alerts"]
        if enable.waitForExistence(timeout: 5) {
            enable.tap()
            let allow = springboard.buttons["Allow"]
            if allow.waitForExistence(timeout: 5) { allow.tap() }
        }
        let addSet = app.buttons["add-set"].firstMatch
        addSet.tap()
        addSet.tap()
        startRest("60 s")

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
        // The alert ignores a tap while it is still opening.
        for _ in 0..<3 where alert.exists { log.tap(); _ = alert.waitForNonExistence(timeout: 4) }
        capture("en-island-after-alert")

        // The island ignores a hold while it is still changing.
        let progress = text("7/8 sets")
        for _ in 0..<3 where !progress.exists {
            springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.035)).press(forDuration: 1.2)
            _ = progress.waitForExistence(timeout: 4)
        }
        XCTAssertTrue(progress.exists, "The alert logged a set and started the next rest")
        capture("en-island-expanded")
        log.tap()
        XCTAssertTrue(text("8/8 sets").waitForExistence(timeout: 10), "The Live Activity logged the last set")
        capture("en-island-finished")
        app.activate()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '8/8'")).firstMatch.waitForExistence(timeout: 10))
        capture("en-island-back-in-app")
    }

    /// Uses the real Lock Screen, which slides over everything when pulled down from the top.
    func testTheWorkoutIsOnTheLockScreenAlsoAfterClosingTheApp() throws {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let sets = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "/6 sets")).firstMatch
        func pullDownTheLockScreen() {
            XCUIDevice.shared.press(.home)
            sleep(1)
            let top = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.001))
            top.press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.9)))
        }
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        let start = app.buttons["start-workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        start.tap()
        XCTAssertTrue(app.buttons["minimize-workout"].waitForExistence(timeout: 10))
        pullDownTheLockScreen()
        XCTAssertTrue(sets.waitForExistence(timeout: 10), "The running workout is on the Lock Screen")
        capture("en-lock-screen")

        XCUIDevice.shared.press(.home)
        app.terminate()
        app.launch()
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        openTab(4)
        let status = app.staticTexts["live-activity-status"]
        XCTAssertTrue(status.waitForExistence(timeout: 10))
        XCTAssertTrue(status.label.contains("It is on"), status.label)
        // Off and on again.
        let toggle = app.switches["Show on Lock Screen"].firstMatch
        toggle.switches.firstMatch.exists ? toggle.switches.firstMatch.tap() : toggle.tap()
        XCTAssertTrue(status.waitForNonExistence(timeout: 10))
        toggle.switches.firstMatch.exists ? toggle.switches.firstMatch.tap() : toggle.tap()
        XCTAssertTrue(waitUntil { status.exists && status.label.contains("It is on") }, "Turning it on again is enough")
        pullDownTheLockScreen()
        XCTAssertTrue(sets.waitForExistence(timeout: 10), "It is back on the Lock Screen")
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

        app.launchArguments = ["-ui-test-store-id", UUID().uuidString, "-training.language", "en"]
        app.launchEnvironment["UI_TEST_SEED"] = nil
        app.launch()
        chooseBackupFolder()
        app.buttons["folder-backup"].firstMatch.tap()
        let confirm = app.buttons.matching(identifier: "restore-confirm").firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Restored from'")).firstMatch.waitForExistence(timeout: 5))
        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.buttons["history-session"].firstMatch.waitForExistence(timeout: 5))
    }

    private func chooseBackupFolder(canReopen: Bool = true) {
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Data & backups"].tap()
        app.buttons["daily-backups"].tap()
        XCTAssertTrue(app.buttons["choose-backup-folder"].waitForExistence(timeout: 5))
        app.buttons["choose-backup-folder"].tap()
        let browse = app.tabBars["DOC.browsingModeTabBar"].buttons["Browse"]
        // The system's picker sometimes does not come up, or opens without answering taps: then everything starts again once.
        func again() {
            app.terminate()
            app.launch()
            chooseBackupFolder(canReopen: false)
        }
        if !browse.waitForExistence(timeout: 30), canReopen { return again() }
        XCTAssertTrue(browse.exists)
        browse.tap()
        let phone = app.cells.matching(NSPredicate(format: "label CONTAINS 'On My iPhone' OR identifier CONTAINS 'On My iPhone'")).firstMatch
        if phone.waitForExistence(timeout: 4) { phone.tap() }
        let bar = app.navigationBars["FullDocumentManagerViewControllerNavigationBar"]
        // The picker can start inside the app's own folder, which does not outlive the app.
        let parent = bar.buttons.matching(NSPredicate(format: "identifier == 'BackButton' AND label == 'On My iPhone'")).firstMatch
        if parent.waitForExistence(timeout: 2) { parent.tap() }
        let name = "Gym backups"
        let folder = app.cells.matching(NSPredicate(format: "label CONTAINS %@ OR identifier CONTAINS %@", name, name)).firstMatch
        let title = bar.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        if !folder.waitForExistence(timeout: 4) {
            bar.buttons["More"].tap()
            let create = app.buttons["New Folder"].firstMatch
            XCTAssertTrue(create.waitForExistence(timeout: 15))
            create.tap()
            if !app.keyboards.firstMatch.waitForExistence(timeout: 15) {
                let field = app.textFields.firstMatch
                if field.exists, field.isHittable { field.tap() }
                if !app.keyboards.firstMatch.waitForExistence(timeout: 5), canReopen { return again() }
            }
            XCTAssertTrue(app.keyboards.firstMatch.exists)
            app.typeText(name + "\n")
            // The return key can arrive before the name is accepted.
            let done = app.keyboards.buttons["Done"].firstMatch
            if !app.keyboards.firstMatch.waitForNonExistence(timeout: 3), done.exists, done.isHittable { done.tap() }
            // On a busy Mac the picker can take long to list a new folder, or list it only when the location is opened again.
            if !eitherExists(folder, title, seconds: 15) {
                if browse.exists, browse.isHittable { browse.tap() }
                if phone.waitForExistence(timeout: 4) { phone.tap() }
                if !eitherExists(folder, title, seconds: 10), canReopen { return again() }
            }
        }
        // A new folder can open by itself.
        if !title.waitForExistence(timeout: 3) { folder.tap() }
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        let open = bar.buttons["Open"].firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        capture("en-folder-picker")
        // The picker ignores a tap while it is still opening the folder.
        for _ in 0..<3 where open.exists { open.tap(); _ = open.waitForNonExistence(timeout: 4) }
        XCTAssertTrue(app.buttons["folder-backup"].firstMatch.waitForExistence(timeout: 10), "The folder holds a backup")
    }

    private func eitherExists(_ first: XCUIElement, _ second: XCUIElement, seconds: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(seconds)
        repeat {
            if first.exists || second.waitForExistence(timeout: 1) { return true }
        } while Date() < end
        return false
    }

    func testClosingTheAppMidWorkoutLosesNothing() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        let start = app.buttons["start-workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        start.tap()
        startRest("120 s")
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
        XCTAssertTrue(waitUntil { let timer = self.app.buttons["rest-timer"]; return timer.exists && timer.label.contains(":") }, "The rest is still running")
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

    func testRepeatingTheLastWorkout() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        finishWorkout()
        app.buttons["completion-done"].tap()
        XCTAssertTrue(app.buttons["start-suggested-workout"].waitForExistence(timeout: 10))
        capture("en-start-card")
        app.buttons["repeat-workout"].tap()
        XCTAssertTrue(totals("0/6").waitForExistence(timeout: 5), "The same exercises and set counts are waiting")
        XCTAssertEqual(app.buttons.matching(identifier: "workout-exercise").count, 2)
    }

    func testArrangingAWorkoutAndItsRests() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        let exercises = app.buttons.matching(identifier: "workout-exercise")
        XCTAssertTrue(exercises.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["live-record"].waitForExistence(timeout: 5), "The best sets so far are marked")
        capture("en-session-record")

        let rest = app.buttons["exercise-rest"]
        scroll(to: rest)
        rest.tap()
        XCTAssertTrue(app.buttons["2:30"].waitForExistence(timeout: 5))
        app.buttons["2:30"].tap()
        capture("en-session-rest")
        app.buttons["save-rest"].tap()
        XCTAssertTrue(waitUntil { rest.label.contains("2:30") }, "The chosen rest is shown")

        // The search opens on the exercise's main muscle. Switching keeps the finished sets.
        app.buttons["change-exercise"].tap()
        XCTAssertTrue(app.buttons["chosen-muscle"].waitForExistence(timeout: 5))
        capture("en-change-muscle")
        pickExercise("kettlebell", id: nil)
        XCTAssertTrue(app.buttons["Switch now, keep finished sets"].waitForExistence(timeout: 5))
        capture("en-change-question")
        app.buttons["Switch now, keep finished sets"].tap()
        XCTAssertTrue(waitUntil { exercises.count == 3 })
        XCTAssertTrue(exercises.element(boundBy: 1).isSelected, "The new exercise is open")
        XCTAssertFalse(exercises.element(boundBy: 0).isSelected, "Only the open exercise is selected")
        capture("en-session-library-exercise")

        // Holding a picture and dragging it moves the exercise.
        let last = exercises.element(boundBy: 2).label
        exercises.element(boundBy: 2).press(forDuration: 0.45, thenDragTo: exercises.element(boundBy: 0), withVelocity: .slow, thenHoldForDuration: 0.6)
        XCTAssertTrue(waitUntil { exercises.element(boundBy: 0).label == last }, "Dragging the picture changes the order")
        XCTAssertFalse(exercises.element(boundBy: 0).isSelected, "Moving a picture does not open it")
        capture("en-session-dragged")
        // It can also move back by one place, and a tap still opens an exercise.
        let first = exercises.element(boundBy: 0).label
        exercises.element(boundBy: 0).press(forDuration: 0.45, thenDragTo: exercises.element(boundBy: 1), withVelocity: .slow, thenHoldForDuration: 0.2)
        XCTAssertTrue(waitUntil { exercises.element(boundBy: 1).label == first }, "The picture moved one place later")
        XCTAssertFalse(exercises.element(boundBy: 0).isSelected)
        exercises.element(boundBy: 0).tap()
        XCTAssertTrue(waitUntil { exercises.element(boundBy: 0).isSelected })

        app.buttons["arrange-strip"].tap()
        XCTAssertTrue(app.buttons["save-order"].waitForExistence(timeout: 5))
        capture("en-session-arrange")
        let handles = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Reorder' AND NOT label CONTAINS 'exercises'"))
        let moved = exercises.element(boundBy: 1).label
        // Above the first row the list may put the exercise back.
        let top = handles.element(boundBy: 0).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1))
        handles.element(boundBy: 1).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.6, thenDragTo: top, withVelocity: .slow, thenHoldForDuration: 0.5)
        app.buttons["save-order"].tap()
        XCTAssertTrue(waitUntil { exercises.element(boundBy: 0).label == moved }, "The order changed")
    }

    func testChangingAnExerciseInHistoryAndNamingNewOnes() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.tabBars.buttons.element(boundBy: 1).waitForExistence(timeout: 20))
        openTab(1)
        let session = app.descendants(matching: .any)["history-session"].firstMatch
        XCTAssertTrue(session.waitForExistence(timeout: 5))
        session.tap()
        let change = app.buttons.matching(identifier: "change-exercise").firstMatch
        scroll(to: change)
        capture("en-history-change")
        change.tap()
        pickExercise("machine chest", id: "machine_press")
        let changed = app.buttons.matching(identifier: "exercise-header").matching(NSPredicate(format: "label CONTAINS 'Machine Chest Press'")).firstMatch
        XCTAssertTrue(changed.waitForExistence(timeout: 10), "The sets moved to the chosen exercise")
        capture("en-history-changed")

        // A known name cannot be added again.
        openTab(2)
        app.buttons["Add exercise"].tap()
        let name = app.textFields["exercise-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Lat pull down")
        XCTAssertTrue(app.buttons["known-exercise"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(waitUntil { !self.app.buttons["save-exercise"].isEnabled })
        capture("en-known-name")
        app.buttons["Cancel"].tap()

        // An unknown one can, with its muscles.
        app.buttons["Add exercise"].tap()
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Atlas Stone\n")
        let body = app.descendants(matching: .any)["body-front"].firstMatch, quads = app.buttons["muscle-quads"]
        scroll(to: body)
        body.coordinate(withNormalizedOffset: CGVector(dx: 0.42, dy: 0.58)).tap()
        XCTAssertTrue(quads.waitForExistence(timeout: 5))
        XCTAssertEqual(quads.value as? String, "Primary")
        quads.tap()
        XCTAssertTrue(waitUntil { quads.value as? String == "Assisting" })
        capture("en-own-muscles")
        XCTAssertTrue(waitUntil { self.app.buttons["save-exercise"].isEnabled })
        app.buttons["save-exercise"].tap()
        XCTAssertTrue(app.navigationBars["Atlas Stone"].waitForExistence(timeout: 10), "The new exercise opens")
        XCTAssertTrue(app.staticTexts["Quads"].firstMatch.exists)
        capture("en-own-exercise")
        app.navigationBars.buttons.element(boundBy: 0).tap()

        // Exercises that count for no muscle are listed. A similar known one offers its muscles.
        app.navigationBars.buttons["More"].firstMatch.tap()
        app.buttons["Exercises without muscles"].tap()
        XCTAssertTrue(app.navigationBars["Exercises without muscles"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "identifier == 'unclassified-exercise' AND label CONTAINS 'Atlas Stone'")).firstMatch.exists)
        capture("en-unclassified")
    }

    func testOwnMusclesInArmenianWithLargeText() throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "hy", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        XCTAssertTrue(app.buttons["minimize-workout"].waitForExistence(timeout: 10))
        app.buttons["minimize-workout"].tap()
        XCTAssertTrue(app.buttons["current-workout"].waitForExistence(timeout: 5))
        openTab(2)
        capture("hy-workout-bar")

        // A similar known exercise fills in the muscles and pictures.
        app.buttons["Ավելացնել վարժություն"].tap()
        let name = app.textFields["exercise-name"], filled = app.descendants(matching: .any)["filled-in"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Single-Leg Seated Leg Curl\n")
        XCTAssertTrue(app.buttons["known-exercise"].firstMatch.waitForExistence(timeout: 10))
        centre(filled)
        XCTAssertTrue(filled.exists)
        capture("hy-filled-in")
        let hamstrings = app.buttons["muscle-hamstrings"]
        XCTAssertTrue(hamstrings.waitForExistence(timeout: 5))
        centre(hamstrings)
        capture("hy-own-muscles")
        app.buttons["save-exercise"].tap()
        XCTAssertTrue(waitUntil { !name.exists })
        capture("hy-own-exercise")
    }

    func testANewExerciseIsFilledInFromTheClosestOne() throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "en"]
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launchEnvironment["UI_TEST_AI"] = "1"
        app.launch()
        openTab(2)
        app.buttons["Add exercise"].tap()
        let name = app.textFields["exercise-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Kettlebell Pendlay Row\n")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'looks like the same exercise'")).firstMatch.waitForExistence(timeout: 10), "The model's answer is shown")
        XCTAssertTrue(app.buttons["known-exercise"].firstMatch.label.contains("Pendlay Row"))
        XCTAssertTrue(app.descendants(matching: .any)["filled-in"].firstMatch.exists)
        capture("en-same-exercise")
        let borrowed = app.staticTexts["borrowed-pictures"]
        scroll(to: borrowed)
        XCTAssertTrue(borrowed.label.contains("Pendlay Row"))
        capture("en-borrowed-pictures")
        app.buttons["save-exercise"].tap()
        XCTAssertTrue(app.navigationBars["Kettlebell Pendlay Row"].waitForExistence(timeout: 10))
        XCTAssertTrue(borrowed.waitForExistence(timeout: 5), "The card shows whose pictures it has")
        capture("en-new-card")
    }

    func testTheWeekIsReviewedOnToday() throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "en"]
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make(earlierThisWeek: 1)
        app.launchEnvironment["UI_TEST_AI"] = "1"
        app.launch()
        let words = app.descendants(matching: .any)["weekly-words"].firstMatch, insight = app.descendants(matching: .any).matching(identifier: "weekly-insight")
        XCTAssertTrue(words.waitForExistence(timeout: 20))
        XCTAssertTrue(words.label.contains("Written for the test"))
        scroll(to: insight.element(boundBy: 2))
        XCTAssertEqual(insight.count, 3)
        capture("en-weekly-review")
        // A record opens its exercise.
        let record = app.buttons["weekly-insight"].firstMatch
        XCTAssertTrue(record.label.contains("New record"))
        record.tap()
        XCTAssertTrue(waitUntil { !record.exists || !record.isHittable })

        // The model does not write Armenian, so the insights stand alone.
        app.terminate()
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "hy", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        XCTAssertTrue(insight.firstMatch.waitForExistence(timeout: 20))
        XCTAssertFalse(words.exists)
        scroll(to: insight.firstMatch)
        capture("hy-weekly-review")
    }

    func testTheMonthlyReportIsReadAndShared() throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "en"]
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        openTab(3)
        let link = app.buttons["monthly-report"]
        XCTAssertTrue(link.waitForExistence(timeout: 20))
        link.tap()
        let total = app.descendants(matching: .any)["report-total"].firstMatch, month = app.buttons["choose-month"]
        XCTAssertTrue(total.waitForExistence(timeout: 10), seen)
        XCTAssertTrue(total.label.contains("Workouts"), total.label)
        capture("en-report")
        app.buttons["report-volume"].tap()
        XCTAssertTrue(waitUntil { total.label.contains("kg") }, total.label)

        // The sample lifts more every week, so the last month always has records.
        let record = app.buttons["open-exercise"].firstMatch
        scroll(to: record)
        XCTAssertTrue(record.label.contains("Weight: "), record.label)
        capture("en-report-records")
        opensExercise(record, "the monthly report")
        let days = app.descendants(matching: .any)["report-days"].firstMatch, radar = app.descendants(matching: .any)["report-radar"].firstMatch
        scroll(to: days)
        capture("en-report-days")
        scroll(to: radar)
        capture("en-report-muscles")
        let more = app.buttons["report-more-muscles"], muscles = app.descendants(matching: .any).matching(identifier: "report-muscle")
        scroll(to: more)
        let before = muscles.count
        more.tap()
        XCTAssertTrue(waitUntil { muscles.count > before }, "The list opens")
        for _ in 0..<6 { app.swipeUp() }
        capture("en-report-end")

        // Under the title bar it counts as hittable, but the bar takes the tap.
        for _ in 0..<12 where !month.isHittable || month.frame.minY < app.navigationBars.firstMatch.frame.maxY { app.swipeDown() }
        let current = month.label
        app.buttons["Previous month"].tap()
        XCTAssertTrue(waitUntil { month.label != current }, "The month before opens. \(month.frame) under \(app.navigationBars.firstMatch.frame)")
        capture("en-report-previous")
        app.buttons["share-report"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["ActivityListView"].waitForExistence(timeout: 10), "The share sheet opens")
        capture("en-report-share")
    }

    func testTheMonthlyReportInArmenianWithLargeText() throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "hy", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        openTab(3)
        let link = app.buttons["monthly-report"]
        XCTAssertTrue(link.waitForExistence(timeout: 20))
        link.tap()
        let total = app.descendants(matching: .any)["report-total"].firstMatch
        XCTAssertTrue(total.waitForExistence(timeout: 10), seen)
        capture("hy-report")
        for (name, element) in [("records", app.buttons["open-exercise"].firstMatch), ("days", app.descendants(matching: .any)["report-days"].firstMatch),
                                ("radar", app.descendants(matching: .any)["report-radar"].firstMatch), ("muscles", app.descendants(matching: .any)["report-muscle"].firstMatch)] {
            for _ in 0..<2 { scroll(to: element) }
            XCTAssertTrue(element.exists, name)
            capture("hy-report-" + name)
        }
    }

    func testChoosingByMuscleInArmenianWithLargeText() throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "hy", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        XCTAssertTrue(app.buttons["change-exercise"].waitForExistence(timeout: 5))
        capture("hy-change-header")
        app.buttons["change-exercise"].tap()
        let muscle = app.buttons["chosen-muscle"]
        XCTAssertTrue(muscle.waitForExistence(timeout: 5))
        capture("hy-change-muscle")
        let before = muscle.label
        app.descendants(matching: .any)["body-front"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.42, dy: 0.58)).tap()
        XCTAssertTrue(waitUntil { muscle.exists && muscle.label != before }, "Tapping the body chooses another muscle")
        capture("hy-change-tapped")
        app.swipeUp()
        capture("hy-change-options")
    }

    func testSwappingInThePlanAndSharingAWorkout() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        finishWorkout()
        app.buttons["completion-done"].tap()
        app.buttons["suggest-workout"].tap()
        let planned = app.buttons.matching(identifier: "planned-exercise"), swap = app.buttons["swap-exercise"].firstMatch
        XCTAssertTrue(app.buttons["start-suggested-workout"].waitForExistence(timeout: 10))
        scroll(to: swap)
        capture("en-plan-swap")
        let before = Set(planned.allElementsBoundByIndex.map(\.label))
        swap.tap()
        let other = app.collectionViews.buttons.firstMatch
        XCTAssertTrue(other.waitForExistence(timeout: 5))
        capture("en-plan-swap-menu")
        other.tap()
        XCTAssertTrue(waitUntil { Set(planned.allElementsBoundByIndex.map(\.label)) != before }, "The plan uses the chosen exercise")

        openTab(3)
        let trained = app.buttons["trained-exercises"]
        scroll(to: trained)
        trained.tap()
        let bench = app.buttons.matching(identifier: "trained-exercise").matching(NSPredicate(format: "label CONTAINS 'Barbell Bench Press'")).firstMatch
        XCTAssertTrue(bench.waitForExistence(timeout: 5))
        capture("en-trained-exercises")
        bench.tap()
        let reps = app.segmentedControls.buttons["Reps"]
        scroll(to: reps)
        reps.tap()
        XCTAssertTrue(reps.isSelected)
        capture("en-trend-reps")

        openTab(1)
        let session = app.descendants(matching: .any)["history-session"].firstMatch
        XCTAssertTrue(session.waitForExistence(timeout: 5))
        session.tap()
        app.buttons["share-workout"].tap()
        XCTAssertTrue(app.buttons["Share as text"].waitForExistence(timeout: 5))
        capture("en-share")
        app.buttons["Export file"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["ActivityListView"].waitForExistence(timeout: 10), "The share sheet opens")
        capture("en-share-file")
    }

    func testAnAddedLibraryExerciseHasItsAnimation() {
        app.launch()
        openTab(2)
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 15))
        search.tap()
        search.typeText("kettlebell upright")
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Kettlebell Upright Row'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.navigationBars["Kettlebell Upright Row"].waitForExistence(timeout: 5))
        // The button appears once both pictures are loaded and the movement plays.
        let pause = app.buttons["Pause movement"]
        XCTAssertTrue(pause.waitForExistence(timeout: 30))
        capture("en-added-exercise-start")
        pause.tap()
        XCTAssertTrue(app.buttons["Play movement"].waitForExistence(timeout: 5))
        capture("en-added-exercise")
    }

    func testWorkoutOptionsOpenTheirPages() throws { try checkWorkoutOptions("en", discard: "Discard workout") }
    func testWorkoutOptionsInArmenianWithLargeText() throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", "hy", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        try checkWorkoutOptions("hy", discard: "Չեղարկել մարզումը")
    }

    private func checkWorkoutOptions(_ language: String, discard: String) throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        let start = app.buttons["start-workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        start.tap()
        func choose(_ id: String) {
            let options = app.buttons["workout-options"], choice = app.buttons[id]
            XCTAssertTrue(options.waitForExistence(timeout: 10))
            options.tap()
            XCTAssertTrue(choice.waitForExistence(timeout: 5))
            if id == "workout-note" { capture(language + "-workout-options") }
            XCTAssertTrue(choice.isHittable, "Every choice fits without scrolling")
            choice.tap()
        }
        choose("workout-note")
        XCTAssertTrue(app.staticTexts["0 / 4000"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        choose("arrange-exercises")
        XCTAssertTrue(app.buttons["save-order"].waitForExistence(timeout: 5))
        app.buttons["save-order"].tap()
        choose("discard-workout")
        // The question has the same words as the choice, which is gone by then.
        let confirm = app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != 'discard-workout'", discard)).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        capture(language + "-discard")
        confirm.tap()
        XCTAssertTrue(app.buttons["workout-options"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons["start-suggested-workout"].firstMatch.waitForExistence(timeout: 10), "Nothing is running any more")
    }

    private func openExerciseMenu() {
        let menu = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Options for '")).firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        menu.tap()
    }

    /// Searches in the picker. Without an identifier the first library exercise is chosen.
    private func pickExercise(_ query: String, id: String?) {
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText(query)
        let found = id.map { app.buttons["exercise-" + $0] } ?? app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'exercise-repdb-'")).firstMatch
        XCTAssertTrue(found.waitForExistence(timeout: 5))
        capture("en-picker-" + query)
        found.tap()
    }

    func testImportedNamesAreMatchedAndMerged() throws {
        try checkMatching("en", settings: "Settings", backups: "Data & backups", separate: "Keep separate", another: "Choose another exercise")
        // The unknown exercise is still separate. Its own page can move it too.
        openTab(2)
        app.navigationBars.buttons["More"].firstMatch.tap()
        app.buttons["Duplicate exercises"].tap()
        let row = app.buttons["exercise-match"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(row.label.contains("Atlas Stone"))
        XCTAssertTrue(app.buttons["merge-exercises"].label.contains("1"), "Only the name that is known is chosen")
        row.tap()
        app.buttons["Choose another exercise"].tap()
        pickExercise("goblet", id: "goblet")
        XCTAssertTrue(waitUntil { row.label.contains("Goblet Squat") })
        capture("en-duplicates")
        app.buttons["merge-exercises"].tap()
        XCTAssertTrue(app.buttons["undo-merge"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["No exercises to merge"].waitForExistence(timeout: 10))
        capture("en-duplicates-merged")
        app.buttons["undo-merge"].tap()
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Undo brings the exercise back")
    }

    func testImportedNamesInArmenianWithLargeText() throws {
        try checkMatching("hy", settings: "Կարգավորումներ", backups: "Տվյալներ և պահուստներ", separate: "Թողնել առանձին", another: "Ընտրել այլ վարժություն",
                          extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
    }

    private func checkMatching(_ language: String, settings: String, backups: String, separate: String, another: String, extra: [String] = []) throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", language] + extra
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launchEnvironment["UI_TEST_IMPORT"] = try SampleBackup.otherApp()
        app.launch()
        XCTAssertTrue(app.tabBars.buttons[settings].waitForExistence(timeout: 20))
        app.tabBars.buttons[settings].tap()
        centre(app.buttons[backups])
        app.buttons[backups].tap()
        XCTAssertTrue(app.buttons["import-backup"].waitForExistence(timeout: 5))
        app.buttons["import-backup"].tap()
        let rows = app.buttons.matching(identifier: "exercise-match")
        func row(_ name: String) -> XCUIElement { rows.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch }
        let pulldown = row("LAT PULL-DOWN")
        for _ in 0..<8 where !pulldown.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(pulldown.exists)
        capture("\(language)-import-names")
        centre(row("Seated Leg Curl"))
        row("Seated Leg Curl").tap()
        XCTAssertTrue(app.buttons[separate].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons[another].exists)
        capture("\(language)-import-options")
        app.buttons[separate].tap()
        centre(app.buttons["confirm-import"])
        capture("\(language)-import-names-end")
        app.buttons["confirm-import"].tap()
        XCTAssertTrue(waitUntil { !self.app.buttons["confirm-import"].exists })
    }

    func testWideAndNarrowSetsAreKeptApart() throws {
        try checkStyles("en", wide: "Wide", narrow: "Narrow")
    }

    func testSetStylesInArmenianWithLargeText() throws {
        try checkStyles("hy", wide: "Լայն", narrow: "Նեղ", extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
    }

    private func checkStyles(_ language: String, wide: String, narrow: String, extra: [String] = []) throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", language] + extra
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        let add = app.buttons["add-set"], style = app.buttons["set-style"], log = app.buttons["log-set"]
        for name in [wide, narrow] {
            centre(add)
            add.tap()
            XCTAssertTrue(style.waitForExistence(timeout: 5))
            centre(style)
            style.tap()
            let choice = app.buttons[name].firstMatch
            XCTAssertTrue(choice.waitForExistence(timeout: 5))
            choice.tap()
            XCTAssertTrue(waitUntil { style.value as? String == name })
            capture("\(language)-style-\(name == wide ? "wide" : "narrow")")
            centre(log)
            log.tap()
            let logged = app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'logged-set' AND label CONTAINS %@", name)).firstMatch
            XCTAssertTrue(logged.waitForExistence(timeout: 5), "The logged set names its style")
        }
        capture("\(language)-style-logged")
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

    func testTheWorkoutStaysOpenAndASetCanBeUndone() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        XCTAssertTrue(totals("6/6").waitForExistence(timeout: 5))
        for _ in 0..<3 { app.swipeDown(velocity: .fast) }
        XCTAssertTrue(app.buttons["minimize-workout"].isHittable, "Swiping down does not close the workout")

        app.buttons["exercise-info"].tap()
        let close = app.buttons["close-exercise-info"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        capture("en-session-info")
        let top = app.navigationBars.containing(.button, identifier: "close-exercise-info").firstMatch
        top.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
        XCTAssertTrue(close.waitForNonExistence(timeout: 5), "Swiping down closes the exercise")
        XCTAssertTrue(totals("6/6").exists, "The workout is still open below it")

        app.buttons["undo-set"].firstMatch.tap()
        XCTAssertTrue(totals("5/6").waitForExistence(timeout: 5), "The check mark undoes the set")
        let log = app.buttons["log-set"], title = app.staticTexts["current-set"]
        XCTAssertTrue(title.label.hasPrefix("Set 1 of "))
        XCTAssertTrue(log.label.contains("Log set 1"))
        capture("en-session-undone")
        log.tap()
        XCTAssertTrue(totals("6/6").waitForExistence(timeout: 5), "The set kept its values")
    }

    func testAHeldPictureCanBeDroppedInTheTrash() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        let exercises = app.buttons.matching(identifier: "workout-exercise")
        XCTAssertTrue(totals("6/6").waitForExistence(timeout: 5))
        let kept = exercises.element(boundBy: 0).label
        // Holding alone changes nothing.
        exercises.element(boundBy: 1).press(forDuration: 1.2)
        XCTAssertEqual(exercises.count, 2)
        XCTAssertFalse(app.buttons["picture-remove"].exists, "Holding opens no options")
        // The trash can is in the middle, just below the strip.
        let trash = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
            .withOffset(CGVector(dx: 0, dy: exercises.element(boundBy: 1).frame.maxY + 46))
        exercises.element(boundBy: 1).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.6, thenDragTo: trash, withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertTrue(totals("3/3").waitForExistence(timeout: 5), "It is removed without a question")
        XCTAssertTrue(waitUntil { exercises.count == 1 && exercises.firstMatch.label == kept })
        XCTAssertTrue(exercises.firstMatch.isSelected, "The exercise that is left is open")
    }

    func testAddingAnExerciseStartsWithSuggestions() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        XCTAssertTrue(totals("6/6").waitForExistence(timeout: 5))
        app.buttons["add-exercise"].firstMatch.tap()
        let suggested = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'suggested-'"))
        XCTAssertTrue(suggested.firstMatch.waitForExistence(timeout: 5))
        capture("en-picker-suggested")
        let name = suggested.firstMatch.identifier
        suggested.firstMatch.tap()
        XCTAssertTrue(waitUntil { self.app.buttons.matching(identifier: "workout-exercise").count == 3 }, "\(name) was added")
    }

    func testTappingTheOpenPictureShowsTheExercise() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        let second = app.buttons.matching(identifier: "workout-exercise").element(boundBy: 1), close = app.buttons["close-exercise-info"]
        XCTAssertTrue(totals("6/6").waitForExistence(timeout: 5))
        second.tap()
        XCTAssertTrue(waitUntil { second.isSelected })
        XCTAssertFalse(close.exists, "The first tap opens the sets")
        second.tap()
        XCTAssertTrue(close.waitForExistence(timeout: 5), "The second tap opens the exercise")
        capture("en-session-picture-info")
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
        XCTAssertTrue(second.isSelected)
        openExerciseMenu()
        XCTAssertTrue(app.buttons["exercise-move-earlier"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["suggest-normal"].isSelected)
        capture("en-session-exercise-menu")
        let never = app.buttons["suggest-never"]
        never.tap()
        XCTAssertTrue(never.waitForNonExistence(timeout: 5))
        openExerciseMenu()
        XCTAssertTrue(waitUntil { never.isSelected }, "It can be chosen without training preferences")
        capture("en-session-never-suggest")
    }

    func testTheNextExerciseIsShownWhenOneIsDone() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        // Long enough for a slow machine. The test closes it with a tap.
        app.launchEnvironment["UI_TEST_NEXT_EXERCISE"] = "60"
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        let exercises = app.buttons.matching(identifier: "workout-exercise"), undo = app.buttons["undo-set"].firstMatch
        let moment = app.descendants(matching: .any)["next-exercise"].firstMatch
        XCTAssertTrue(totals("6/6").waitForExistence(timeout: 5))
        exercises.element(boundBy: 1).tap()
        XCTAssertTrue(waitUntil { exercises.element(boundBy: 1).isSelected })
        let next = exercises.element(boundBy: 1).label
        undo.tap()
        XCTAssertTrue(totals("5/6").waitForExistence(timeout: 5))
        exercises.element(boundBy: 0).tap()
        XCTAssertTrue(waitUntil { exercises.element(boundBy: 0).isSelected })
        undo.tap()
        XCTAssertTrue(totals("4/6").waitForExistence(timeout: 5))
        XCTAssertFalse(moment.exists, "Nothing is shown while the exercise has sets left")

        app.buttons["log-set"].tap()
        XCTAssertTrue(moment.waitForExistence(timeout: 10), "The next exercise is shown")
        XCTAssertTrue(moment.label.contains(next))
        capture("en-session-next")
        moment.tap()
        XCTAssertTrue(moment.waitForNonExistence(timeout: 10), "A tap continues")
        XCTAssertTrue(waitUntil { exercises.element(boundBy: 1).isSelected }, "The next exercise is open")
    }

    func testARecordIsMarkedAndTheRingClosesAtTheEnd() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launchEnvironment["UI_TEST_NEXT_EXERCISE"] = "2"
        // Long enough for a slow machine. The test closes it with a tap.
        app.launchEnvironment["UI_TEST_FINISH"] = "60"
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        let marked = app.buttons.matching(identifier: "logged-set").matching(NSPredicate(format: "label CONTAINS 'Personal record'"))
        XCTAssertTrue(totals("6/6").waitForExistence(timeout: 5))
        XCTAssertTrue(waitUntil { marked.count == 1 }, "Only the first of equal sets holds the record")
        app.buttons["undo-set"].firstMatch.tap()
        XCTAssertTrue(totals("5/6").waitForExistence(timeout: 5))
        app.buttons["Increase Weight in kilograms"].tap()
        let weight = try XCTUnwrap(app.textFields["set-weight"].value as? String)
        XCTAssertNotEqual(weight, "60")
        app.buttons["log-set"].tap()
        XCTAssertTrue(totals("6/6").waitForExistence(timeout: 5))
        XCTAssertTrue(waitUntil { marked.count == 1 && marked.firstMatch.label.contains(weight) }, "The heavier set takes over the record")
        capture("en-session-record-set")

        app.buttons["finish-workout"].tap()
        let confirm = app.buttons.matching(identifier: "finish-confirm").firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        let moment = app.descendants(matching: .any)["finish-moment"].firstMatch
        XCTAssertTrue(moment.waitForExistence(timeout: 10), "The finished workout is shown")
        XCTAssertTrue(waitUntil { moment.label.contains("2,960 kg") }, "The total counts up")
        capture("en-finish-moment")
        moment.tap()
        XCTAssertTrue(app.buttons["completion-done"].waitForExistence(timeout: 10), "A tap continues to the summary")
        capture("en-finish-summary")
    }

    func testTheWeightOfABodyweightExerciseCanBeRaisedFromZero() {
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        app.buttons["add-exercise"].tap()
        pickExercise("pull-up", id: "pull_up")
        let weight = app.textFields["set-weight"], less = app.buttons["Decrease Weight in kilograms"], more = app.buttons["Increase Weight in kilograms"]
        XCTAssertTrue(more.waitForExistence(timeout: 5))
        XCTAssertFalse(less.isEnabled, "Nothing is below zero")
        more.tap()
        XCTAssertTrue(waitUntil { weight.value as? String == "2.5" })
        more.tap()
        XCTAssertTrue(waitUntil { weight.value as? String == "5" })
        less.tap()
        less.tap()
        XCTAssertTrue(waitUntil { weight.value as? String == "0" && !less.isEnabled })
    }

    func testEditingANumberEndsWithATapOutside() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        XCTAssertTrue(totals("6/6").waitForExistence(timeout: 5))
        app.buttons["undo-set"].firstMatch.tap()
        XCTAssertTrue(totals("5/6").waitForExistence(timeout: 5))
        let weight = app.textFields["set-weight"], amount = app.textFields["set-amount"], keyboard = app.keyboards.firstMatch

        weight.tap()
        XCTAssertTrue(keyboard.waitForExistence(timeout: 10))
        weight.typeText("65")
        // Another field takes the keyboard over.
        amount.tap()
        amount.typeText("9")
        XCTAssertEqual(amount.value as? String, "9", "The keyboard stays for the other field")
        XCTAssertFalse(app.buttons["rest-timer"].exists, "The rest timer does not cover the set while typing")
        capture("en-session-typing")
        app.staticTexts["current-set"].tap()
        XCTAssertTrue(keyboard.waitForNonExistence(timeout: 10), "A tap outside the fields closes the keyboard")
        XCTAssertEqual(weight.value as? String, "65")
        XCTAssertEqual(amount.value as? String, "9")

        XCTAssertTrue(app.buttons["rest-timer"].waitForExistence(timeout: 10), "The rest timer returns")

        // The bar at the top is outside as well, and a button does its work with the same tap.
        amount.tap()
        XCTAssertTrue(keyboard.waitForExistence(timeout: 10))
        app.buttons["exercise-info"].tap()
        let close = app.buttons["close-exercise-info"]
        XCTAssertTrue(close.waitForExistence(timeout: 10), "One tap leaves the field and presses the button")
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 10))
        XCTAssertFalse(keyboard.exists)

        amount.tap()
        XCTAssertTrue(keyboard.waitForExistence(timeout: 10))
        app.staticTexts["current-set"].swipeUp(velocity: .slow)
        XCTAssertTrue(keyboard.waitForNonExistence(timeout: 10), "Scrolling closes the keyboard")
    }

    func testLoggingWithoutAWeight() {
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 15))
        app.buttons["start-workout"].tap()
        app.buttons["add-exercise"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("kettlebell upright")
        let exercise = app.buttons["exercise-kettlebell_upright_row"]
        XCTAssertTrue(exercise.waitForExistence(timeout: 5))
        exercise.tap()
        let log = app.buttons["log-set"]
        XCTAssertTrue(log.waitForExistence(timeout: 5))
        XCTAssertTrue(log.isEnabled)
        log.tap()
        XCTAssertTrue(app.staticTexts["missing-value"].waitForExistence(timeout: 5), "Repetitions are asked for")
        app.textFields["set-amount"].typeText("8")
        if !log.isHittable { app.swipeUp() }
        log.tap()
        XCTAssertTrue(loggedSetNamed("0 kg × 8").waitForExistence(timeout: 5))
    }

    private func loggedSetNamed(_ load: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'logged-set' AND label CONTAINS %@", load)).firstMatch
    }

    func testWaistToHeightRatio() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.tabBars.buttons["Progress"].tap()
        app.buttons["metric-body"].firstMatch.tap()
        let height = app.textFields["height"]
        XCTAssertTrue(height.waitForExistence(timeout: 5))
        height.tap()
        height.typeText("172")
        XCTAssertTrue(app.staticTexts["0.500"].waitForExistence(timeout: 5))
        capture("en-waist-height")
    }

    func testHistoryCalendarAndWorkoutDetails() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.tabBars.buttons["History"].tap()
        let days = app.buttons.matching(identifier: "training-day"), card = app.buttons["history-session"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        capture("en-history-calendar")
        let latest = card.label
        // Where the body stands under the workout it belongs to. Months differ in height, so the page itself may move.
        let front = app.descendants(matching: .any)["body-front"].firstMatch
        XCTAssertTrue(front.waitForExistence(timeout: 5))
        let offset = front.frame.minY - card.frame.minY, height = front.frame.height
        app.buttons["Previous month"].tap()
        XCTAssertTrue(days.firstMatch.waitForExistence(timeout: 5))
        try visibleDay().tap()
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in card.exists && card.label != latest }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [changed], timeout: 5), .completed, "Choosing a day shows its workout")
        XCTAssertTrue(waitUntil { abs(front.frame.minY - card.frame.minY - offset) < 1 && abs(front.frame.height - height) < 1 },
                      "The body keeps its place when the day changes")
        card.tap()
        XCTAssertTrue(app.staticTexts["Muscles trained"].waitForExistence(timeout: 5))
        capture("en-history-detail")
        app.swipeUp()
        capture("en-history-detail-sets")
        app.navigationBars.buttons.firstMatch.tap()
        app.swipeUp()
        capture("en-history-list")
    }

    func testExercisesOpenWhereverTheyAppear() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        finishWorkout()
        XCTAssertTrue(app.buttons["export-workout"].exists || app.buttons["completion-done"].waitForExistence(timeout: 5))
        opensExercise(app.buttons["exercise-header"].firstMatch, "the workout summary")
        app.buttons["completion-done"].tap()

        openTab(1)
        let card = app.buttons["history-session"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        capture("en-open-history")
        opensExercise(app.buttons["open-exercise"].firstMatch, "the day in History", name: "en-open-exercise")
        // A card partly under the title bar counts as hittable, but the bar takes the tap.
        for _ in 0..<3 where !card.isHittable || card.frame.minY < app.navigationBars.firstMatch.frame.maxY { app.swipeDown() }
        card.tap()
        XCTAssertTrue(app.buttons["edit-workout"].waitForExistence(timeout: 5))
        opensExercise(app.buttons["exercise-header"].firstMatch, "a past workout")
        capture("en-open-workout")

        app.buttons["edit-workout"].tap()
        XCTAssertTrue(app.buttons["amend-cancel"].waitForExistence(timeout: 5))
        opensExercise(app.buttons["exercise-header"].firstMatch, "the edit page")
        scroll(to: app.buttons["amend-add-exercise"])
        app.buttons["amend-add-exercise"].tap()
        XCTAssertTrue(app.buttons["about-exercise"].firstMatch.waitForExistence(timeout: 5))
        capture("en-open-picker")
        opensExercise(app.buttons["about-exercise"].firstMatch, "the exercise picker")
    }

    /// Opens an exercise, checks that its page explains it, and goes back.
    private func opensExercise(_ element: XCUIElement, _ place: String, name: String? = nil) {
        scroll(to: element)
        element.tap()
        XCTAssertTrue(app.buttons["Pause movement"].firstMatch.waitForExistence(timeout: 5) || app.buttons["Play movement"].firstMatch.exists, "An exercise opens from \(place)")
        if let name { capture(name) }
        for _ in 0..<5 where !app.staticTexts["Common mistakes"].exists { app.swipeUp() }
        XCTAssertTrue(app.staticTexts["Common mistakes"].exists)
        if let name { capture(name + "-2") }
        app.navigationBars.buttons["BackButton"].firstMatch.tap()
        XCTAssertTrue(element.waitForExistence(timeout: 5))
    }

    func testMusclesAndMonthsRespondToTouch() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        let front = app.descendants(matching: .any)["body-front"].firstMatch, detail = app.staticTexts["muscle-detail"]
        XCTAssertTrue(front.waitForExistence(timeout: 10))
        for _ in 0..<4 where front.frame.maxY > app.frame.maxY - 170 { app.swipeUp(velocity: .slow) }
        tapChest(front)
        XCTAssertTrue(detail.waitForExistence(timeout: 5))
        XCTAssertEqual(detail.label, "Chest")
        capture("en-muscle-today")
        let all = app.buttons["muscle-exercises"]
        for _ in 0..<3 where !all.isHittable { app.swipeUp(velocity: .slow) }
        all.tap()
        XCTAssertTrue(app.navigationBars["Chest"].waitForExistence(timeout: 5))
        capture("en-muscle-exercises")

        openTab(1)
        let summary = app.staticTexts["month-summary"]
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        let month = app.buttons["choose-month"], current = month.label
        let height = try visibleDay().frame.midY / app.frame.height
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: height))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: height)))
        XCTAssertTrue(waitUntil { month.label != current }, "Swiping the calendar shows the previous month")
        capture("en-history-swiped")
        app.buttons["Next month"].tap()
        XCTAssertTrue(waitUntil { month.label == current })

        XCTAssertTrue(front.waitForExistence(timeout: 5))
        capture("en-history-day")
        for _ in 0..<3 where front.frame.maxY > app.frame.maxY - 170 { app.swipeUp(velocity: .slow) }
        let muscle = app.buttons["muscle-shoulders"].firstMatch
        for _ in 0..<3 where !muscle.isHittable { app.swipeUp(velocity: .slow) }
        muscle.tap()
        XCTAssertTrue(detail.waitForExistence(timeout: 5))
        capture("en-muscle-history")
        app.buttons["muscle-work"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars.buttons["Edit"].waitForExistence(timeout: 5), "The exercise opens from the body map")
    }

    /// Opens the pages that no other test visits. Pictures are taken in both languages, dark mode and large text.
    func testEveryOtherPageInEnglish() throws { try visitPages("en") }
    func testEveryOtherPageInArmenianDarkMode() throws {
        XCUIDevice.shared.appearance = .dark
        addTeardownBlock { @MainActor in XCUIDevice.shared.appearance = .light }
        try visitPages("hy")
    }
    func testEveryOtherPageWithLargeText() throws { try visitPages("en", prefix: "en-large", extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]) }

    private func visitPages(_ language: String, prefix: String? = nil, extra: [String] = []) throws {
        let prefix = prefix ?? language, english = language == "en"
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", language] + extra
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        finishWorkout()
        app.buttons["completion-done"].tap()

        openTab(3)
        XCTAssertTrue(app.buttons["metric-weights"].waitForExistence(timeout: 10))
        capture("\(prefix)-page-progress")
        scroll(to: app.buttons["strength-exercise"].firstMatch)
        capture("\(prefix)-page-strength")

        openTab(2)
        app.segmentedControls.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(app.buttons["start-routine"].firstMatch.waitForExistence(timeout: 10))
        capture("\(prefix)-page-routines")
        app.segmentedControls.buttons.element(boundBy: 0).tap()
        let exercise = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'recent-exercise-'")).element(boundBy: 2)
        // The body takes most of the page at large text.
        scroll(to: exercise)
        XCTAssertTrue(exercise.waitForExistence(timeout: 5))
        exercise.tap()
        XCTAssertTrue(app.navigationBars.buttons[english ? "Edit" : "Խմբագրել"].waitForExistence(timeout: 5))
        capture("\(prefix)-page-exercise")
        app.swipeUp()
        capture("\(prefix)-page-exercise-2")

        openTab(4)
        let preferences = app.buttons[english ? "Training preferences" : "Մարզման նախընտրություններ"].firstMatch
        XCTAssertTrue(preferences.waitForExistence(timeout: 5))
        capture("\(prefix)-page-settings")
        preferences.tap()
        let save = app.buttons["save-preferences"], dumbbells = app.buttons["equipment-dumbbells"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled, "Nothing has changed yet")
        capture("\(prefix)-page-preferences")
        let strength = app.segmentedControls.buttons[english ? "Strength" : "Ուժ"]
        strength.tap()
        scroll(to: dumbbells)
        dumbbells.tap()
        save.tap()
        XCTAssertTrue(preferences.waitForExistence(timeout: 5), "Saving returns to Settings")
        preferences.tap()
        XCTAssertTrue(strength.waitForExistence(timeout: 5))
        XCTAssertTrue(strength.isSelected, "The goal was saved")
        scroll(to: dumbbells)
        XCTAssertTrue(dumbbells.isSelected, "The choice was saved")
        scroll(to: app.buttons["delete-old-answers"])
        capture("\(prefix)-page-preferences-2")
        app.buttons["delete-old-answers"].tap()
        app.buttons[english ? "Delete answers" : "Ջնջել պատասխանները"].firstMatch.tap()
        XCTAssertTrue(app.buttons["delete-old-answers"].waitForNonExistence(timeout: 5), "Unused answers can be deleted")
    }

    /// Position in the tab bar, which is the same in both languages. The bar shrinks while scrolling and returns with a pull.
    private func openTab(_ index: Int) {
        for _ in 0..<4 where !app.tabBars.buttons.element(boundBy: 4).exists { app.swipeDown() }
        // A closing workout still covers the bar, and a tap on it is lost.
        let tab = app.tabBars.buttons.element(boundBy: index)
        XCTAssertTrue(waitUntil { tab.isHittable }, "Covered by: \(seen)")
        tab.tap()
    }

    /// Drags in short steps until the element is between the workout's pinned header and the timer. A swipe can overshoot at large text.
    private func centre(_ element: XCUIElement) {
        let area = app.frame
        for _ in 0..<14 {
            let isBelow = !element.exists || element.frame.midY > area.height * 0.8
            guard isBelow || element.frame.minY < area.height * 0.42 else { return }
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)), to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: isBelow ? 0.42 : 0.82))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
    }

    /// Opens the small timer in the corner and starts one of its rests.
    private func startRest(_ length: String) {
        let timer = app.buttons["rest-timer"], rest = app.buttons[length]
        XCTAssertTrue(timer.waitForExistence(timeout: 5))
        if !rest.exists { timer.tap() }
        XCTAssertTrue(rest.waitForExistence(timeout: 5))
        rest.tap()
    }

    private func scroll(to element: XCUIElement) {
        for _ in 0..<8 {
            // A row that is still moving in the list can have no place, or be gone the next moment. Only a snapshot asks for it without failing the test.
            if let frame = try? element.snapshot().frame, app.frame.contains(CGPoint(x: frame.midX, y: frame.midY)), frame.maxY < app.frame.maxY - 100,
               element.exists, element.isHittable { return }
            app.swipeUp(velocity: .slow)
        }
    }

    /// A training day of the month on screen. Its neighbours are loaded as well.
    private func visibleDay() throws -> XCUIElement {
        try XCTUnwrap(app.buttons.matching(identifier: "training-day").allElementsBoundByIndex.first { app.frame.contains($0.frame) })
    }

    /// Touches the figure itself, not the muscle's name.
    private func tapChest(_ figure: XCUIElement) { figure.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.24)).tap() }

    /// Reading the page once can take several seconds on GitHub's machines.
    /// The field that the keyboard types into.
    private var focus: String {
        let field = app.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        return field.exists ? "\(field.elementType.rawValue) \(field.identifier) '\(field.label)' \(field.frame)" : "no field"
    }

    /// What is on the screen, for the message of a failed test. Its pictures are not in the log.
    private var seen: String {
        let labels = app.descendants(matching: .any).allElementsBoundByIndex.prefix(300).filter { !$0.label.isEmpty }.map { "\($0.elementType.rawValue):\($0.label.prefix(60))" }
        return labels.joined(separator: " | ")
    }

    private func waitUntil(_ condition: @escaping () -> Bool) -> Bool {
        XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in condition() }, object: nil)], timeout: 20) == .completed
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
        XCTAssertTrue(waitUntil { row.exists && row.label != deleted }, "The workout leaves history")
    }

    func testRestTimerTechniqueAndTrends() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        let start = app.buttons["start-workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        start.tap()
        startRest("60 s")
        let timer = app.buttons["rest-timer"]
        XCTAssertTrue(waitUntil { timer.exists && timer.label.contains(":") })
        timer.tap()
        XCTAssertTrue(app.buttons["Stop"].waitForExistence(timeout: 5))
        capture("en-rest")
        app.buttons["Stop"].tap()
        XCTAssertTrue(waitUntil { timer.exists && !timer.label.contains(":") }, "The rest is over")
        app.buttons["minimize-workout"].tap()

        app.tabBars.buttons["Library"].tap()
        let bench = app.buttons["recent-exercise-bench"]
        XCTAssertTrue(app.buttons["Add exercise"].waitForExistence(timeout: 5))
        scroll(to: bench)
        bench.tap()
        let pause = app.buttons["Pause movement"]
        XCTAssertTrue(pause.waitForExistence(timeout: 5), "The clip of the exercise plays by itself")
        XCTAssertTrue(app.descendants(matching: .any)["exercise-clip"].exists, "The bench press has its own clip")
        pause.tap()
        XCTAssertTrue(app.buttons["Play movement"].waitForExistence(timeout: 5))
        capture("en-technique")
        let mistake = app.buttons["mistake-bench--shoulders"]
        scroll(to: mistake)
        mistake.tap()
        XCTAssertTrue(app.descendants(matching: .any)["mistake-clip"].waitForExistence(timeout: 15), "The mistake plays next to the right movement: \(seen)")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Do this instead'")).firstMatch.waitForExistence(timeout: 15), "The advice is seen without scrolling: \(seen)")
        capture("en-mistake")
        app.buttons["close-mistake"].tap()
        XCTAssertTrue(mistake.waitForExistence(timeout: 5))

        openTab(3)
        XCTAssertTrue(app.staticTexts["Weight trend"].waitForExistence(timeout: 10))
        capture("en-progress")
        let allTime = app.buttons["All"].firstMatch
        XCTAssertTrue(allTime.waitForExistence(timeout: 5), "The weight history has a period")
        allTime.tap()
        XCTAssertTrue(waitUntil { allTime.isSelected })
        app.buttons["metric-weights"].firstMatch.tap()
        let unusual = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Unusual'")).firstMatch
        XCTAssertTrue(app.navigationBars["Body weight"].waitForExistence(timeout: 5))
        app.swipeUp()
        XCTAssertTrue(unusual.waitForExistence(timeout: 10), "A weigh-in far from its neighbours is flagged")
        capture("en-unusual")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["metric-body"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Measurements"].waitForExistence(timeout: 5))
        capture("en-measurements")
    }

    /// A menu gives the keyboard back to the field that was left for it. When the set is logged, that field is gone.
    func testTheKeyboardIsGoneAfterAMenuAndALoggedSet() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.buttons["start-workout"].tap()
        app.buttons["add-set"].firstMatch.tap()
        let weight = app.textFields["set-weight"], style = app.buttons["set-style"], keyboard = app.keyboards.firstMatch
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        weight.tap()
        weight.typeText("50")
        style.tap()
        app.buttons["Wide"].firstMatch.tap()
        // The keyboard may stay with its field, where typing goes on.
        XCTAssertTrue(waitUntil { style.value as? String == "Wide" })
        app.textFields["set-amount"].tap()
        app.textFields["set-amount"].typeText("8")
        style.tap()
        app.buttons["Narrow"].firstMatch.tap()
        XCTAssertTrue(waitUntil { style.value as? String == "Narrow" })
        let before = "\(keyboard.exists) \(focus)"
        app.buttons["log-set"].tap()
        XCTAssertTrue(waitUntil { !keyboard.exists }, "Logging the set closes the keyboard. Before: \(before). After: \(focus). \(seen)")
        app.buttons["minimize-workout"].tap()
        openTab(4)
    }

    func testCardioIsLoggedInMinutesWithALevel() {
        app.launch()
        let start = app.buttons["start-workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        start.tap()
        app.buttons["add-exercise"].tap()
        pickExercise("stationary bike", id: "repdb-stationary-bike")
        let amount = app.textFields["set-amount"], level = app.textFields["set-level"]
        XCTAssertTrue(level.waitForExistence(timeout: 5), "A machine has a level")
        XCTAssertFalse(app.textFields["set-weight"].exists)
        amount.tap()
        amount.typeText("20")
        level.tap()
        level.typeText("8")
        capture("en-cardio")
        // The same time in the other unit, and back.
        let unit = app.buttons["time-unit"].firstMatch
        unit.tap()
        XCTAssertTrue(waitUntil { amount.value as? String == "1200" })
        unit.tap()
        XCTAssertTrue(waitUntil { amount.value as? String == "20" })
        XCTAssertTrue(waitUntil { !self.app.keyboards.firstMatch.exists }, "Changing the unit leaves the field")
        XCTAssertTrue(app.buttons["start-hold"].label.contains("Start timer"))
        let log = app.buttons["log-set"]
        if !log.isHittable { app.swipeUp() }
        log.tap()
        let logged = app.descendants(matching: .any)["logged-set"].firstMatch
        XCTAssertTrue(logged.waitForExistence(timeout: 5))
        XCTAssertTrue(logged.label.contains("20 min") && logged.label.contains("level 8"), logged.label)
        capture("en-cardio-logged")
        XCTAssertTrue(waitUntil { !self.app.keyboards.firstMatch.exists }, "The keyboard is gone with the field: \(focus)")

        // The running workout is on the Lock Screen, and Settings says so.
        app.buttons["minimize-workout"].tap()
        openTab(4)
        XCTAssertTrue(app.staticTexts["live-activity-status"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["live-activity-status"].label.contains("It is on"), app.staticTexts["live-activity-status"].label)
        capture("en-live-activity-status")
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

    /// Every page with a body to tap: no choice on it or around it may move it.
    func testTheBodyStaysInPlace() throws {
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        let body = BodyWatch(app: app)
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))

        // The week on Today.
        body.show()
        body.checkMuscle("Today")

        openTab(2)
        let panes = app.segmentedControls.firstMatch
        XCTAssertTrue(panes.waitForExistence(timeout: 15))
        panes.buttons.element(boundBy: 1).tap()
        app.buttons["new-routine"].tap()
        let save = app.buttons["save-routine"]
        XCTAssertTrue(waitUntil { save.exists && save.isEnabled })
        body.checkFocus("Routine")
        app.buttons["Cancel"].tap()

        panes.buttons.element(boundBy: 0).tap()
        app.buttons["Add exercise"].tap()
        let name = app.textFields["exercise-name"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Atlas Stone\n")
        body.show()
        body.checkMuscle("New exercise", taps: 3)
        app.buttons["Cancel"].tap()

        openTab(1)
        let session = app.buttons["history-session"].firstMatch
        XCTAssertTrue(session.waitForExistence(timeout: 10))
        body.show()
        body.checkMuscle("History")
        // Scrolling to the body can leave the row under the title, where a tap does not reach it.
        for _ in 0..<4 where !session.exists || session.frame.minY < 150 { app.swipeDown(velocity: .slow) }
        let place = session.frame
        session.tap()
        XCTAssertTrue(app.buttons["edit-workout"].waitForExistence(timeout: 15), "Tapped at \(place). \(seen)")
        // The records arrive a moment later and push the muscles down.
        scroll(to: app.staticTexts["Muscles trained"])
        body.show()
        body.checkMuscle("Workout")
        XCTAssertEqual(body.moved, [])
    }

    func testTheBodyStaysInPlaceWhilePlanning() {
        app.launch()
        let body = BodyWatch(app: app)
        let suggestion = app.buttons["suggest-workout"].firstMatch
        XCTAssertTrue(suggestion.waitForExistence(timeout: 20))
        suggestion.tap()
        XCTAssertTrue(app.buttons["focus-full"].waitForExistence(timeout: 10))
        body.checkFocus("Today’s workout")
        capture("en-steady-focus")

        // The second body of the page, for sore muscles.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Anything sore?'")).firstMatch.tap()
        body.index = 1
        body.show()
        body.checkMuscle("Sore")
        capture("en-steady-sore")
        body.index = 0

        openTab(4)
        app.buttons["Training preferences"].firstMatch.tap()
        body.show()
        body.checkMuscle("Priorities")

        openTab(0)
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["start-workout"].firstMatch.tap()
        app.buttons["Add exercise"].firstMatch.tap()
        XCTAssertTrue(body.front.waitForExistence(timeout: 10))
        body.checkMuscle("Exercise picker")
        capture("en-steady-picker")
        XCTAssertEqual(body.moved, [])
    }

    /// Taps around a body and notes every step after which it stood somewhere else.
    private final class BodyWatch {
        let app: XCUIApplication
        var index = 0
        private(set) var moved: [String] = []

        init(app: XCUIApplication) { self.app = app }

        var front: XCUIElement { app.descendants(matching: .any).matching(identifier: "body-front").element(boundBy: index) }

        /// Scrolls until the whole figure is between the title and the bars at the bottom.
        func show() {
            for _ in 0..<6 where !front.exists || front.frame.maxY > app.frame.maxY - 170 { app.swipeUp(velocity: .slow) }
            XCTAssertTrue(front.waitForExistence(timeout: 5))
            if front.frame.minY < 130 { app.swipeDown(velocity: .slow) }
        }

        func check(_ step: String, _ act: () -> Void) {
            let before = front.frame
            act()
            // Long enough for the rows to settle.
            sleep(1)
            let after = front.frame
            if abs(after.minY - before.minY) > 1 || abs(after.minX - before.minX) > 1 || abs(after.height - before.height) > 1 {
                moved.append("\(step): \(before) → \(after)")
            }
        }

        /// Chooses the chest until it is cleared again.
        func checkMuscle(_ page: String, taps: Int = 2) {
            for tap in 1...taps { check("\(page), chest, tap \(tap)") { touch(0.4, 0.24) } }
        }

        func checkFocus(_ page: String) {
            for focus in ["stretching", "upper", "stretching", "full"] { check("\(page), \(focus)") { app.buttons["focus-\(focus)"].tap() } }
            check("\(page), chest") { touch(0.4, 0.24) }
            check("\(page), chest and quads") { touch(0.42, 0.58) }
            check("\(page), no quads") { touch(0.42, 0.58) }
            check("\(page), nothing") { touch(0.4, 0.24) }
        }

        private func touch(_ x: Double, _ y: Double) { front.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap() }
    }

    func testTheBodyKeepsItsSizeWhileMusclesAreChosen() {
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Settings"].waitForExistence(timeout: 15))
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Training preferences"].firstMatch.tap()
        let front = app.descendants(matching: .any)["body-front"].firstMatch
        scroll(to: front)
        XCTAssertTrue(front.waitForExistence(timeout: 5))
        capture("en-priorities-none")
        let size = front.frame.size
        let chosen = app.staticTexts["chosen-priorities"]
        // The chest, then a forearm, which counts with the arms.
        front.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.26)).tap()
        XCTAssertTrue(chosen.waitForExistence(timeout: 5))
        XCTAssertEqual(chosen.label, "Chest")
        XCTAssertEqual(front.frame.size.height, size.height, accuracy: 1)
        front.coordinate(withNormalizedOffset: CGVector(dx: 0.14, dy: 0.42)).tap()
        XCTAssertTrue(waitUntil { chosen.label == "Chest, Arms" }, chosen.label)
        XCTAssertEqual(front.frame.size.height, size.height, accuracy: 1)
        XCTAssertEqual(front.frame.size.width, size.width, accuracy: 1)
        capture("en-priorities-chosen")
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
