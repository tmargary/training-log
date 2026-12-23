import XCTest
@testable import TrainingCore

final class WorkoutHistoryTests: XCTestCase {
    private let bench = ExerciseDefinition(id: "bench", en: "Bench Press", hy: "Մամլում", unit: .reps)
    private let squat = ExerciseDefinition(id: "squat", en: "Squat", hy: "Նստացատկ", unit: .reps)
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(identifier: "UTC") ?? .current
        return value
    }

    private func workout(_ day: String, note: String = "") throws -> WorkoutSession {
        let start = try XCTUnwrap(ISO8601DateFormatter().date(from: day + "T10:00:00Z"))
        var workout = WorkoutSession(startedAt: start)
        try workout.addExercise(bench, at: start)
        try workout.addExercise(squat, at: start)
        try workout.logSet(exerciseID: workout.exercises[0].id, setID: workout.exercises[0].sets[0].id, weightKg: 40, amount: 8, rir: nil, at: start)
        if !note.isEmpty { try workout.updateNote(note, at: start) }
        try workout.finish(at: start.addingTimeInterval(2700))
        return workout
    }

    func testMonthsAndWorkoutsAreNewestFirst() throws {
        let sessions = [try workout("2026-11-30"), try workout("2026-12-01"), try workout("2026-12-20"), WorkoutSession()]
        let months = WorkoutHistory().months(sessions, calendar: calendar)
        XCTAssertEqual(months.map(\.workouts.count), [2, 1])
        XCTAssertEqual(months.first?.workouts.first?.id, sessions[2].id)
        XCTAssertEqual(months.first?.workouts.first?.durationMinutes, 45)
    }

    func testSearchIgnoresSkippedExercisesAndCoversNotes() throws {
        let sessions = [try workout("2026-12-01"), try workout("2026-12-02", note: "Felt strong")]
        func count(_ query: String) -> Int { WorkoutHistory().months(sessions, matching: query, calendar: calendar).flatMap(\.workouts).count }
        XCTAssertEqual(count("bench"), 2)
        XCTAssertEqual(count("squat"), 0, "The squat was planned but never logged")
        XCTAssertEqual(count("strong"), 1)
        XCTAssertEqual(count("  "), 2)
    }
}
