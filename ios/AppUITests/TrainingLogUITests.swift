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
        let finish = app.buttons["finish-workout"]
        if !finish.isHittable { app.swipeUp() }
        finish.tap()
        // SwiftUI confirmation dialogs can expose nested accessibility buttons for one action.
        let confirmation = app.sheets["Finish this workout?"].buttons.matching(identifier: "finish-confirm").firstMatch
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.tap()
        let summaryDone = app.buttons["completion-done"]
        XCTAssertTrue(summaryDone.waitForExistence(timeout: 5))
        summaryDone.tap()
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
        app.launchEnvironment["UI_TEST_SEED"] = try sampleBackup()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
        app.tabBars.buttons["History"].tap()
        let row = app.descendants(matching: .any)["history-session"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()

        addSetToFirstExercise(amount: "11")
        capture("en-amend")
        app.buttons["amend-cancel"].tap()
        let discard = app.buttons["Discard changes"].firstMatch
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        discard.tap()
        XCTAssertTrue(app.buttons["edit-workout"].waitForExistence(timeout: 5))
        XCTAssertFalse(loggedSet(containing: "11").exists, "Discarded edits must not reach history")

        addSetToFirstExercise(amount: "12")
        app.buttons["amend-save"].tap()
        XCTAssertTrue(app.buttons["amend-save"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(loggedSet(containing: "12").waitForExistence(timeout: 5))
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

    private func loggedSet(containing amount: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'logged-set' AND label CONTAINS '33' AND label CONTAINS %@", amount)).firstMatch
    }

    private func walkSeededScreens(language: String) throws {
        app.launchArguments = ["-ui-test-store-id", storeID, "-training.language", language]
        app.launchEnvironment["UI_TEST_SEED"] = try sampleBackup()
        app.launch()
        let resume = app.buttons["start-workout"]
        XCTAssertTrue(resume.waitForExistence(timeout: 20))
        let program = language == "en" ? "This training week" : "Այս մարզման շաբաթը"
        XCTAssertTrue(app.staticTexts[program].waitForExistence(timeout: 10), "Seeded profile enables the program card")
        for page in 1...4 { capture("\(language)-today-\(page)"); app.swipeUp() }
        for _ in 0..<8 where !resume.isHittable { app.swipeDown() }
        resume.tap()
        let finish = app.buttons["finish-workout"]
        for _ in 0..<8 where !(finish.exists && finish.isHittable) { app.swipeUp() }
        finish.tap()
        let confirm = app.buttons.matching(identifier: "finish-confirm").firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.buttons["completion-done"].waitForExistence(timeout: 5))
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
        let exporterOpened = app.buttons["Save"].waitForExistence(timeout: 15)
        capture("\(language)-export")
        XCTAssertTrue(exporterOpened)
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Synthetic history relative to today: seven program weeks, weigh-ins and an active workout with a record.
    private func sampleBackup() throws -> String {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        func date(_ daysAgo: Int) -> Date { calendar.date(byAdding: .day, value: -daysAgo, to: Date())! }
        func session(_ id: String, daysAgo: Int, routine: String, active: Bool = false, lifts: [(String, Double)]) -> [String: Any] {
            let start = (active ? Date().addingTimeInterval(-2700) : date(daysAgo)).timeIntervalSince1970 * 1000
            var value: [String: Any] = ["id": id, "day": routine, "date": formatter.string(from: date(daysAgo)), "status": active ? "active" : "done", "startedAt": start]
            if !active { value["finishedAt"] = start + 2_700_000 }
            value["exercises"] = lifts.map { lift in
                ["ex": lift.0, "sets": (1...3).map { ["done": true, "w": lift.1, "r": 8, "rir": 2, "at": start + Double($0) * 180_000] as [String: Any] }] as [String: Any]
            }
            return value
        }
        var sessions: [String: Any] = [:]
        for week in 1...6 {
            let load = Double(6 - week) * 2.5
            for (offset, routine, lifts) in [
                (0, "A", [("bench", 40 + load), ("lat_pd", 45 + load)]),
                (2, "B", [("squat", 60 + load), ("leg_curl", 30 + load)]),
                (4, "C", [("db_ohp", 14 + load), ("cs_row", 40 + load)])
            ] as [(Int, String, [(String, Double)])] {
                let id = "seed-\(week)-\(routine)"
                sessions[id] = session(id, daysAgo: week * 7 - offset, routine: routine, lifts: lifts)
            }
        }
        sessions["seed-active"] = session("seed-active", daysAgo: 0, routine: "A", active: true, lifts: [("bench", 60), ("lat_pd", 62.5)])
        var weights: [String: Any] = [:]
        for day in stride(from: 1, through: 28, by: 3) { weights[formatter.string(from: date(day))] = ["date": formatter.string(from: date(day)), "kg": 80 + Double(day) / 10] }
        let backup: [String: Any] = ["app": "w26", "version": 1, "sessions": sessions, "weights": weights,
            "settings": ["nativeProfile": ["equipment": "gym", "days": "3", "start": formatter.string(from: date(44))]]]
        return String(decoding: try JSONSerialization.data(withJSONObject: backup), as: UTF8.self)
    }
}
