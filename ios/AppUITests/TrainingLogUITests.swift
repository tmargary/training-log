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
}
