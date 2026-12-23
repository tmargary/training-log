import Foundation
import Testing
@testable import TrainingCore

struct ExerciseMergingTests {
    private let pulldown = ExerciseDefinition(id: "lat_pd", en: "Wide-Grip Lat Pulldown", hy: "Վերին ձգում", unit: .reps)
    private let legCurl = ExerciseDefinition(id: "leg_curl", en: "Seated Leg Curl", hy: "Ոտքերի ծալում", unit: .reps)
    private let pushdown = ExerciseDefinition(id: "single_arm_pushdown", en: "Single-Arm Triceps Pushdown", hy: "Մեկ ձեռքով", unit: .side)
    private let incline = ExerciseDefinition(id: "incline_db", en: "Incline Dumbbell Press", hy: "Թեք մամլում", unit: .reps)
    private let bench = ExerciseDefinition(id: "bench", en: "Barbell Bench Press", hy: "Մամլում", unit: .reps)
    private let pushUp = ExerciseDefinition(id: "push_up", en: "Push-Up", hy: "Հրում", unit: .reps)
    private let plank = ExerciseDefinition(id: "plank", en: "Plank", hy: "Պլանկ", unit: .s)
    private var catalog: [ExerciseDefinition] { [pulldown, legCurl, pushdown, incline, bench, pushUp, plank] }
    private var matcher: ExerciseMatcher { ExerciseMatcher(candidates: catalog, aliases: ["lat pulldown": "lat_pd"]) }

    private func own(_ name: String, unit: ExerciseUnit = .reps) -> ExerciseDefinition { ExerciseDefinition(id: name, en: name, hy: name, unit: unit) }

    @Test(arguments: [("LAT PULL-DOWN", "lat_pd"), ("Bench Press (Barbell)", "bench"), ("Push Ups", "push_up"), ("Triceps Pushdown (single arm)", "single_arm_pushdown")])
    func otherAppsNamesAreRecognised(name: String, id: String) throws {
        let best = try #require(matcher.matches(for: own(name)).first)
        #expect(best.id == id)
        #expect(best.isLikely)
        #expect(best.link.style == .standard)
    }

    @Test func aWordForTheStyleBecomesTheStyle() throws {
        let best = try #require(matcher.matches(for: own("Single-Leg Seated Leg Curl")).first)
        #expect(best.link == ExerciseLink(target: legCurl, style: .single))
        #expect(best.isLikely)
        #expect(ExerciseMatcher.link(own("Something narrow"), to: pulldown).target == pulldown)
    }

    @Test(arguments: ["Yoga", "Decline Dumbbell Press", "Incline Barbell Press", "Սեղմում կրծքով", ""])
    func contradictingOrUnknownNamesHaveNoLikelyMatch(name: String) {
        #expect(matcher.matches(for: own(name)).allSatisfy { !$0.isLikely })
    }

    @Test func secondsAreNeverMatchedWithRepetitions() {
        #expect(matcher.matches(for: own("Plank")).isEmpty)
        #expect(matcher.matches(for: own("Plank", unit: .s)).first?.id == "plank")
    }

    @Test func aCloseSecondIsNotChosenInAdvance() throws {
        let close = ExerciseMatcher(candidates: [own("Barbell Row"), own("Cable Row")])
        let matches = close.matches(for: own("Row"))
        #expect(matches.count == 2)
        #expect(matches.allSatisfy { !$0.isLikely })
    }

    // MARK: Merging

    private let file = """
    {"app":"w26","version":1,"exportedAt":"2026-12-01T10:00:00Z","settings":{"inc":{"Single-Leg Seated Leg Curl":1},"suggestLess":["Single-Leg Seated Leg Curl"],"swaps":{"leg_curl":"Single-Leg Seated Leg Curl"}},
     "exercises":{"Single-Leg Seated Leg Curl":{"name":"Single-Leg Seated Leg Curl","note":"Seat 4"}},
     "sessions":{"a":{"id":"a","status":"done","date":"2026-12-01","startedAt":1796112000000,"finishedAt":1796115600000,"exercises":[
       {"ex":"Single-Leg Seated Leg Curl","sets":[{"done":true,"w":20,"r":10,"at":1796113000000},{"done":true,"w":20,"r":8,"style":"wide","at":1796113100000}]},
       {"ex":"bench","sets":[{"done":true,"w":60,"r":8,"at":1796113200000}]}]}}}
    """
    private let name = "Single-Leg Seated Leg Curl"

    private func plan(into existing: TrainingData = TrainingData()) throws -> ImportPlan {
        try BackupService().preview(Data(file.utf8), existing: existing, catalog: catalog)
    }

    @Test func mergingMovesWorkoutsPreferencesAndNotes() throws {
        let plan = try plan()
        #expect(plan.newWorkouts.count == 1)
        let data = try plan.merging([name: ExerciseLink(target: legCurl, style: .single)]).after
        try data.validate()
        let exercises = try #require(data.workouts.first).exercises
        #expect(exercises.map(\.definition.id) == ["leg_curl", "bench"])
        #expect(exercises[0].sets.map(\.style) == [.single, .wide])
        #expect(exercises[1].sets.map(\.style) == [.standard])
        #expect(data.exercisePreferences(for: "leg_curl") == ExercisePreferences(increment: 1, suggestLess: true))
        #expect(data.exercisePreferences(for: name) == ExercisePreferences())
        #expect(data.replacements.isEmpty)
        #expect(data.records("exercises")[name] == nil)
        #expect(data.records("exercises")["leg_curl"]?["note"].string == "Seat 4")
        // Nothing changes until the plan is confirmed.
        #expect(plan.after.workouts.first?.exercises.first?.definition.id == name)
        #expect(plan.before == TrainingData())
    }

    @Test func theSameFileIsRecognisedAfterMerging() throws {
        let merged = try plan().merging([name: ExerciseLink(target: legCurl, style: .single)]).after
        let again = try plan(into: merged)
        #expect(again.addedWorkouts == 0)
        #expect(again.skippedWorkouts == 1)
        #expect(again.after.workouts == merged.workouts)
        #expect(again.after.collections == merged.collections)
        // A file without settings stays without them.
        let plain = TrainingData(collections: ["weights": .object(["2026-12-22": .object(["kg": .number(75)])])])
        #expect(try BackupService().preview(BackupService().export(plain), existing: TrainingData(), catalog: catalog).after == plain)
        // An older backup of this app is recognised too.
        let native = try BackupService().preview(BackupService().export(plan().after), existing: merged, catalog: catalog)
        #expect(native.skippedWorkouts == 1)
        #expect(native.addedWorkouts == 0)
    }

    @Test func theMergeSurvivesExports() throws {
        let merged = try plan().merging([name: ExerciseLink(target: legCurl, style: .single)]).after
        for bytes in [try BackupService().export(merged), try BackupService().exportWeb(merged)] {
            let data = try BackupService().preview(bytes, existing: TrainingData(), catalog: catalog).after
            #expect(data.workouts.first?.exercises.first?.definition == legCurl)
            #expect(data.workouts.first?.exercises.first?.sets.first?.style == .single)
            #expect(data.storedLinks == merged.storedLinks)
        }
    }

    @Test func oneWorkoutCanBeCorrectedAlone() throws {
        let workout = try #require(plan().after.workouts.first), id = workout.exercises[0].id
        var amendment = try WorkoutAmendment(workout)
        try amendment.changeExercise(id, to: ExerciseMatcher.link(workout.exercises[0].definition, to: legCurl))
        let changed = try amendment.result()
        #expect(changed.exercises.map(\.definition.id) == ["leg_curl", "bench"])
        #expect(changed.exercises[0].id == id)
        #expect(changed.exercises[0].sets.map(\.weightKg) == workout.exercises[0].sets.map(\.weightKg))
        #expect(changed.exercises[0].sets.map(\.style) == [.single, .wide])
        // Counted per side, a set cannot also be one-sided.
        try amendment.changeExercise(id, to: ExerciseLink(target: pushdown))
        #expect(amendment.draft.exercises[0].sets.map(\.style) == [.standard, .wide])
        #expect(throws: DataError.self) { try amendment.changeExercise(id, to: ExerciseLink(target: plank)) }
    }

    @Test func laterMergesAreFollowed() throws {
        var data = try plan().after
        let other = own("My leg curl")
        try data.merge(name, into: ExerciseLink(target: other, style: .single))
        try data.merge(other.id, into: ExerciseLink(target: legCurl))
        #expect(data.workouts.first?.exercises.first?.definition == legCurl)
        #expect(try plan(into: data).skippedWorkouts == 1)
        #expect(throws: DataError.self) { try data.merge("leg_curl", into: ExerciseLink(target: legCurl)) }
        #expect(throws: DataError.self) { try data.merge("leg_curl", into: ExerciseLink(target: plank)) }
    }

    @Test func ownExercisesAreListedUntilTheyAreMerged() throws {
        var data = try plan().after
        let builtIn = Set(catalog.map(\.id))
        #expect(data.ownExercises(except: builtIn).map(\.exercise.id) == [name])
        #expect(data.ownExercises(except: builtIn).map(\.workouts) == [1])
        data.keepSeparate(name)
        #expect(data.separateExercises == [name])
        #expect(try plan(into: data).skippedWorkouts == 1)
        try data.merge(name, into: ExerciseLink(target: legCurl))
        #expect(data.separateExercises.isEmpty)
        #expect(data.ownExercises(except: builtIn).isEmpty)
    }
}
