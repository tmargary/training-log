import XCTest
@testable import TrainingCore

final class SessionExchangeTests: XCTestCase {
    private let bench = ExerciseDefinition(id: "bench", en: "Barbell Bench Press", hy: "Ծանրաձողի սեղմում", unit: .reps)
    private let answer = """
    Here is your session {enjoy}.
    ```json
    {"amoor":1,"title":"Chest","exercises":[{"name":"barbell bench-press","sets":3,"reps":8,"weightKg":60,"rir":2},{"name":"Moon Press","sets":2,"reps":10}]}
    ```
    Good luck! }
    """

    func testAnAnswerWithWordsAroundItIsRead() throws {
        let session = try XCTUnwrap(SessionExchange.parse(answer))
        XCTAssertEqual(session.title, "Chest")
        XCTAssertEqual(session.exercises.count, 2)
        XCTAssertEqual(session.exercises[0].restSeconds, 90)
        let made = SessionExchange.plan(session, catalog: [bench])
        XCTAssertEqual(made.plan.items.map(\.id), ["bench"])
        XCTAssertEqual(made.plan.items[0].load, 60)
        XCTAssertEqual(made.unknown, ["Moon Press"])
    }

    func testWhatMakesNoSenseIsRefused() {
        XCTAssertNil(SessionExchange.parse("Do some squats."))
        XCTAssertNil(SessionExchange.parse(#"{"amoor":1,"exercises":[{"name":"Squat","sets":500,"reps":8}]}"#))
        XCTAssertNil(SessionExchange.parse(#"{"amoor":2,"exercises":[{"name":"Squat","sets":3,"reps":8}]}"#))
    }

    func testTheBriefingCarriesTheFormAndTheExercises() {
        var today = WorkoutCheckIn(minutes: 45)
        today.targets = ["chest"]
        today.onlyTargets = true
        let text = SessionExchange.briefing(data: TrainingData(), exercises: [bench], today: today) { _ in ["chest"] }
        XCTAssertTrue(text.contains("Time: 45 minutes") && text.contains("Train: only chest"))
        XCTAssertTrue(text.contains("\"amoor\":1"))
        XCTAssertTrue(text.contains("- Barbell Bench Press: chest"))
        // Pasting the request back imports nothing; a conversation gives the answer in it.
        XCTAssertNil(SessionExchange.parse(text))
        XCTAssertEqual(SessionExchange.parse(text + "\n" + answer)?.title, "Chest")
    }
}
