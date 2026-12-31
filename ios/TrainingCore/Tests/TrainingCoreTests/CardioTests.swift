import Foundation
import Testing
@testable import TrainingCore

struct CardioTests {
    private let now = Date(timeIntervalSince1970: 1796126400)
    private let bike = ExerciseDefinition(id: "repdb-stationary-bike", en: "Stationary Bike", hy: "Հեծանվային մարզասարք", unit: .s)
    private let plank = ExerciseDefinition(id: "plank", en: "Plank", hy: "Պլանկ", unit: .s)

    private func ride(_ seconds: Double, level: Double?, waiting: Int = 0, daysAgo: Double = 0) throws -> WorkoutSession {
        let start = now.addingTimeInterval(-daysAgo * 86_400)
        var workout = WorkoutSession(startedAt: start)
        try workout.addExercise(bike, at: start)
        for _ in 0..<waiting { try workout.addSet(to: workout.exercises[0].id, at: start) }
        try workout.logSet(exerciseID: workout.exercises[0].id, setID: workout.exercises[0].sets[0].id, weightKg: nil, amount: seconds, rir: nil, level: level, at: start.addingTimeInterval(1))
        if waiting == 0 { try workout.finish(at: start.addingTimeInterval(100)) }
        return workout
    }

    @Test(arguments: [("12", 720.0), ("12.5", 750), ("12,5", 750), ("6:11", 371), ("0:30", 30), (" 20 ", 1200)])
    func minutesAreRead(_ text: String, _ seconds: Double) { #expect(TimeUnit.minutes.seconds(from: text) == seconds) }

    @Test(arguments: ["", "abc", "6:75", "6:", ":30", "1:2:3", "-1:30"])
    func unclearMinutesAreRefused(_ text: String) { #expect(TimeUnit.minutes.seconds(from: text) == nil) }

    @Test(arguments: [0, 30, 59, 60, 371, 1200, 86_400]) func timeIsReadBackAsWritten(_ seconds: Double) {
        for unit in TimeUnit.allCases { #expect(unit.seconds(from: unit.text(seconds)) == seconds) }
    }

    @Test func minutesHaveShortTexts() {
        #expect(TimeUnit.minutes.text(1200) == "20")
        #expect(TimeUnit.minutes.text(371) == "6:11")
        #expect(TimeUnit.seconds.text(371) == "371")
        // Typed by mistake, before it is refused.
        #expect(!TimeUnit.minutes.text(1e30).isEmpty)
    }

    @Test func cardioCountsMinutesUntilTheUserChooses() throws {
        var data = TrainingData()
        #expect(data.timeUnit(for: bike.id) == .minutes)
        #expect(data.timeUnit(for: plank.id) == .seconds)
        try data.setExercisePreferences(ExercisePreferences(timeUnit: .seconds), for: bike.id)
        try data.setExercisePreferences(ExercisePreferences(increment: 1), for: "bench")
        #expect(data.timeUnit(for: bike.id) == .seconds)
        let read = try BackupService().preview(BackupService().exportWeb(data), existing: TrainingData(), catalog: [bike]).after
        #expect(read.timeUnit(for: bike.id) == .seconds)
        try data.setExercisePreferences(ExercisePreferences(), for: bike.id)
        #expect(data.timeUnit(for: bike.id) == .minutes)
    }

    @Test func machinesHaveTheSettingTheyShow() {
        #expect(Cardio.level(of: bike.id) == .level)
        #expect(Cardio.level(of: "repdb-incline-treadmill-walk") == .incline)
        #expect(Cardio.level(of: "repdb-treadmill-running") == .speed)
        #expect(Cardio.contains("repdb-running") && Cardio.level(of: "repdb-running") == nil)
        #expect(!Cardio.contains(plank.id) && Cardio.level(of: plank.id) == nil)
    }

    @Test func theLevelSurvivesABackupCopyingAndEditing() throws {
        var workout = try ride(1200, level: 8)
        let id = workout.exercises[0].id, set = workout.exercises[0].sets[0].id
        let read = try BackupService().preview(BackupService().exportWeb(TrainingData(workouts: [workout])), existing: TrainingData(), catalog: [bike]).after.workouts[0]
        #expect(read.exercises[0].sets[0].level == 8)
        #expect(read.exercises[0].sets[0].amount == 1200)
        try workout.duplicateSet(exerciseID: id, setID: set)
        #expect(workout.exercises[0].sets[1].level == 8)
        try workout.editSet(exerciseID: id, setID: set, weightKg: nil, amount: 1200, rir: nil, level: 0)
        #expect(workout.exercises[0].sets[0].level == nil)
        #expect(throws: WorkoutError.invalidLevel) { try workout.editSet(exerciseID: id, setID: set, weightKg: nil, amount: 1200, rir: nil, level: 101) }
    }

    @Test func theLevelIsOfferedAgain() throws {
        let past = try ride(1200, level: 8, daysAgo: 3)
        let logging = WorkoutLogging()
        var today = WorkoutSession(startedAt: now)
        try today.addExercise(bike, at: now)
        let first = logging.entry(for: today.exercises[0], index: 0, previous: past.exercises[0].sets)
        #expect(first == WorkoutLogging.Entry(weight: nil, amount: 1200, level: 8))
        // What was done today counts more.
        let harder = try ride(600, level: 10, waiting: 1)
        #expect(logging.entry(for: harder.exercises[0], index: 1, previous: past.exercises[0].sets).level == 10)
    }

    @Test func anotherAIReadsTheLevel() throws {
        #expect(AIWorkout.history(of: try ride(1200, level: 8).exercises[0]) == "1200 level 8")
    }

    @Test func plannedCardioTakesMinutes() {
        let planned = PlannedDay.Exercise(added: bike)
        #expect(planned.sets == 1 && planned.low == 600 && planned.high == 1200)
        #expect(PlannedDay.Exercise(added: plank).low == 20)
    }
}
