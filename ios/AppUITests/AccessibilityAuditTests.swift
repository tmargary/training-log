import XCTest

/// Audits spoken names, touch targets and traits on every main screen.
///
/// Contrast and text scaling are left out: the audit also reports system section headers and content that
/// scrolls behind glass bars, which the app does not control. `ThemeTests` checks contrast instead.
final class AccessibilityAuditTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-ui-test-store-id", UUID().uuidString, "-training.language", "en"]
        app.launchEnvironment["UI_TEST_SEED"] = try SampleBackup.make()
        app.launch()
        XCTAssertTrue(app.buttons["start-workout"].waitForExistence(timeout: 20))
    }

    func testTabs() throws {
        for tab in ["Today", "History", "Library", "Progress", "Settings"] {
            app.tabBars.buttons[tab].tap()
            try audit(tab)
        }
    }

    func testTrainingFrequency() throws {
        let link = app.buttons["training-frequency"]
        for _ in 0..<8 where !(link.exists && link.isHittable && link.frame.maxY < app.frame.maxY - 100) { app.swipeUp(velocity: .slow) }
        link.tap()
        XCTAssertTrue(app.buttons["frequency-chest"].waitForExistence(timeout: 5))
        try audit("Training frequency")
    }

    func testWorkoutScreens() throws {
        app.buttons["start-workout"].tap()
        XCTAssertTrue(app.buttons["add-set"].firstMatch.waitForExistence(timeout: 5))
        try audit("Workout")
        app.buttons["Finish"].firstMatch.tap()
        let confirm = app.buttons.matching(identifier: "finish-confirm").firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        let done = app.buttons["completion-done"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        try audit("Completion")
        done.tap()
        app.tabBars.buttons["History"].tap()
        app.descendants(matching: .any)["history-session"].firstMatch.tap()
        XCTAssertTrue(app.buttons["edit-workout"].waitForExistence(timeout: 5))
        try audit("Workout details")
        app.buttons["edit-workout"].tap()
        XCTAssertTrue(app.buttons["amend-save"].waitForExistence(timeout: 5))
        try audit("Edit workout")
    }

    private func audit(_ screen: String) throws {
        try XCTContext.runActivity(named: "Audit \(screen)") { _ in
            try app.performAccessibilityAudit(for: [.sufficientElementDescription, .hitRegion, .elementDetection, .trait]) { issue in
                // Progress bars are not interactive, so their height is not a touch target.
                if issue.auditType == .hitRegion && issue.element?.elementType == .progressIndicator { return true }
                // The failure message alone does not say where the problem is.
                let place = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame)" } ?? "no element"
                XCTContext.runActivity(named: "Issue on \(screen): \(issue.compactDescription) \(issue.detailedDescription) \(place)") {
                    let picture = XCTAttachment(screenshot: self.app.screenshot())
                    picture.lifetime = .keepAlways
                    picture.name = "en-audit-issue"
                    $0.add(picture)
                }
                return false
            }
        }
    }
}
