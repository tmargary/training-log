import XCTest
@testable import TrainingCore

final class NextExerciseTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_796_200_000)

    private func exercise(_ id: String) -> ExerciseDefinition { ExerciseDefinition(id: id, en: id, hy: id, unit: .reps) }
    private var candidates: [ExerciseDefinition] { ["bench", "incline", "fly", "squat", "row", "curl", "raise"].map(exercise) }

    private func profiles() throws -> [String: ExerciseProfile] {
        func json(_ pattern: String, _ area: String, _ demand: Int, _ roles: String) -> String {
            #"{"roles":\#(roles),"pattern":"\#(pattern)","area":"\#(area)","demand":\#(demand),"bodyweight":false,"dumbbell":false,"increment":2.5,"noEstimate":false,"frames":[],"range":[8,12],"formHy":"","formEn":"","mistakesHy":"","mistakesEn":"","video":""}"#
        }
        let all = [
            "bench": json("push", "upper", 3, #"{"chest":1,"triceps":0.5}"#),
            "incline": json("push", "upper", 2, #"{"chest":1,"triceps":0.5}"#),
            "fly": json("chest", "upper", 1, #"{"chest":1}"#),
            "squat": json("knee", "lower", 3, #"{"quads":1,"glutes":1}"#),
            "row": json("row", "upper", 2, #"{"upperBack":1,"biceps":0.5}"#),
            "curl": json("biceps", "upper", 1, #"{"biceps":1}"#),
            "raise": json("shoulders", "upper", 1, #"{"shoulders":1}"#)
        ]
        return try all.mapValues { try JSONDecoder().decode(ExerciseProfile.self, from: Data($0.utf8)) }
    }

    private func workout(_ ids: [String], started: Date, sets: Int = 3, finished: Bool = true) throws -> WorkoutSession {
        var workout = WorkoutSession(startedAt: started)
        for id in ids {
            try workout.addExercise(exercise(id), at: started)
            let added = workout.exercises[workout.exercises.count - 1].id
            for index in 0..<sets {
                if index > 0 { try workout.addSet(to: added, at: started) }
                try workout.logSet(exerciseID: added, setID: workout.exercises[workout.exercises.count - 1].sets[index].id, weightKg: 20, amount: 8, rir: 2, at: started)
            }
        }
        if finished { try workout.finish(at: started.addingTimeInterval(3600)) }
        return workout
    }

    private func suggest(_ session: WorkoutSession, past: [WorkoutSession] = [], data: TrainingData = TrainingData(), minutes: Double) throws -> [NextExerciseSuggester.Suggestion] {
        var data = data
        data.workouts = past + [session]
        return NextExerciseSuggester(profiles: try profiles())
            .suggestions(from: candidates, session: session, data: data, now: session.startedAt.addingTimeInterval(minutes * 60))
    }

    func testHeavyLiftsComeEarlyAndLightOnesLate() throws {
        let empty = WorkoutSession(startedAt: now)
        let early = try suggest(empty, minutes: 1)
        XCTAssertTrue(["bench", "squat"].contains(early.first?.id))
        XCTAssertEqual(early.first?.reason, .bigWhileFresh)

        let late = try suggest(try workout(["bench", "row"], started: now, finished: false), minutes: 55)
        XCTAssertFalse(late.prefix(3).contains { ["squat", "incline"].contains($0.id) })
        XCTAssertEqual(late.first?.reason, .lightFinisher)
    }

    func testWhatIsDoneOrNeverWantedIsLeftOut() throws {
        var data = TrainingData()
        try data.setSuggestionFrequency(.never, of: exercise("squat"))
        let found = try suggest(try workout(["bench"], started: now, finished: false), data: data, minutes: 10).map(\.id)
        XCTAssertFalse(found.contains("bench"))
        XCTAssertFalse(found.contains("squat"))
        XCTAssertLessThanOrEqual(found.count, 5)
        XCTAssertEqual(Set(found).count, found.count)
    }

    func testAPriorityMuscleLeadsEvenAfterABusyWeek() throws {
        var data = TrainingData()
        data.setRecord(.object(["priorities": .string("chest")]), id: "nativeProfile", collection: "settings")
        let past = try (1...6).map { try workout(["bench", "incline", "fly"], started: now.addingTimeInterval(Double(-$0) * 86_400)) }
        let found = try suggest(try workout(["bench"], started: now, finished: false), past: past, data: data, minutes: 20)
        XCTAssertTrue(["incline", "fly"].contains(found.first?.id))
        XCTAssertEqual(found.prefix(2).filter { ["incline", "fly"].contains($0.id) }.count, 2)
    }

    func testAHabitIsFollowed() throws {
        let past = try (2...4).map { try workout(["bench", "raise", "curl"], started: now.addingTimeInterval(Double(-$0) * 7 * 86_400)) }
        let found = try suggest(try workout(["bench"], started: now, finished: false), past: past, minutes: 25)
        XCTAssertEqual(found.first?.id, "raise")
        XCTAssertEqual(found.first?.reason, .follows(exercise("bench")))
    }
}
