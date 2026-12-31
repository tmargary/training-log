import Foundation
import Testing
import TrainingCore
@testable import TrainingLog

@MainActor
struct WorkoutSessionModelTests {
    private let store: WorkoutStore
    private let model: WorkoutSessionModel
    private let defaults: UserDefaults

    init() throws {
        store = try WorkoutStore(repository: LocalWorkoutRepository(inMemory: true), catalog: WorkoutStore.bundledCatalog())
        let defaults = try #require(UserDefaults(suiteName: "WorkoutSessionModelTests-\(UUID().uuidString)"))
        self.defaults = defaults
        model = WorkoutSessionModel(store: store, timer: RestTimerController(defaults: defaults, asksForAlerts: false), defaults: defaults)
    }

    private func startWorkout(sets: Int) throws {
        #expect(store.start())
        let exercise = try #require(store.exercise("machine_press"))
        // The store accepts one change at a time.
        #expect(store.change { try $0.addExercise(exercise) })
        for _ in 1..<sets { #expect(store.change { try $0.addSet(to: $0.exercises[0].id) }) }
    }

    @Test func `needs a workout`() {
        #expect(throws: WorkoutSessionModel.ActionError.noWorkout) { try model.logNextSet() }
        #expect(model.snapshot == nil)
    }

    @Test func `does not guess missing values`() throws {
        try startWorkout(sets: 1)
        #expect(model.snapshot?.state.setID == nil)
        #expect(throws: WorkoutSessionModel.ActionError.needsValues) { try model.logNextSet() }
    }

    @Test func `logs typed values and starts the rest`() throws {
        try startWorkout(sets: 2)
        let next = try #require(model.nextSet)
        model.keepDraft(SetDraft(weight: "42.5", amount: "8", rir: 1), for: next.set.id)
        try model.logNextSet(expected: next.set.id)
        let logged = try #require(store.active?.exercises[0].sets[0])
        #expect(logged.weightKg == 42.5)
        #expect(logged.amount == 8)
        #expect(logged.rir == 1)
        #expect(model.timer.deadline != nil)
    }

    @Test func `the sets after a typed weight follow it`() throws {
        try startWorkout(sets: 3)
        let sets = try #require(store.active?.exercises.first).sets.map(\.id)
        func weights() throws -> [Double?] {
            let exercise = try #require(store.active?.exercises.first)
            return exercise.sets.indices.map { model.planned($0, of: exercise)?.weight }
        }
        model.keepDraft(SetDraft(weight: "40"), for: sets[2])
        model.keepDraft(SetDraft(weight: "60"), for: sets[0])
        #expect(try weights() == [60, 60, 60])
        model.keepDraft(SetDraft(weight: "50"), for: sets[1])
        #expect(try weights() == [60, 50, 50], "The sets before it stay")
        model.keepDraft(SetDraft(weight: "50", amount: "8"), for: sets[1])
        try #require(model.log(sets[0], in: try #require(store.active?.exercises.first).id, weight: 60, amount: 8, rir: 0))
        #expect(try weights().suffix(2) == [50, 50])
    }

    @Test(arguments: [(nil, 20, true), (3, 20, false), (nil, 100, false)] as [(Int?, Double, Bool)])
    func `asks for the RIR only before a big step`(rir: Int?, weight: Double, asks: Bool) throws {
        let press = try #require(store.exercise("machine_press"))
        #expect(store.start())
        #expect(store.change { try $0.addExercise(press) })
        let set = try #require(model.nextSet)
        #expect(model.log(set.set.id, in: set.exercise.id, weight: weight, amount: 20, rir: rir))
        #expect(store.finishActiveWorkout() != nil)

        let plan = try JSONDecoder().decode(PlannedExercise.self, from: Data(#"{"id":"machine_press","sets":1,"low":10,"high":12,"rir":3,"rest":90,"load":\#(weight),"amount":12,"reason":"steady"}"#.utf8))
        #expect(store.start())
        #expect(store.change { try $0.addExercise(press, prescription: plan) })
        #expect(model.lacksRIR(try #require(store.active?.exercises.first)) == asks)
    }

    @Test func `the weight buttons change the weight of every exercise`() {
        #expect(store.weightStep(for: "pull_up") == 0, "No added weight is suggested")
        #expect(store.weightButtonStep(for: "pull_up") == 2.5)
        #expect(store.weightButtonStep(for: "machine_press") == store.weightStep(for: "machine_press"))
        #expect(store.profiles.keys.allSatisfy { store.weightButtonStep(for: $0) > 0 })
    }

    @Test func `a missing weight counts as zero`() throws {
        try startWorkout(sets: 2)
        let first = try #require(model.nextSet)
        model.keepDraft(SetDraft(amount: "8"), for: first.set.id)
        #expect(model.nextSet?.canLog == true)
        try model.logNextSet()
        #expect(store.active?.exercises[0].sets[0].weightKg == 0)
        // A cleared field stands for the suggestion, and unreadable text for nothing.
        let second = try #require(model.nextSet)
        model.keepDraft(SetDraft(weight: "", amount: ""), for: second.set.id)
        #expect(model.nextSet?.amount == 8)
        model.keepDraft(SetDraft(weight: "abc"), for: second.set.id)
        #expect(model.nextSet?.canLog == false)
    }

    @Test func `undoing a set opens it again and ends its rest`() throws {
        try startWorkout(sets: 2)
        let first = try #require(model.nextSet)
        #expect(model.log(first.set.id, in: first.exercise.id, weight: 40, amount: 8, rir: 1, style: .wide))
        #expect(model.isRepeatedTap())
        #expect(!model.isRepeatedTap(at: Date().addingTimeInterval(1)))
        #expect(model.timer.deadline != nil)
        let logged = try #require(store.active?.exercises[0].sets[0])
        #expect(model.undo(logged, in: first.exercise.id))
        #expect(store.active?.loggedSets == 0)
        #expect(model.timer.deadline == nil)
        #expect(!model.isRepeatedTap())
        let next = try #require(model.nextSet)
        #expect(next.set.id == first.set.id)
        #expect(next.weight == 40 && next.amount == 8 && next.rir == 1 && next.style == .wide)
    }

    @Test func `the kettlebell upright row has muscles, pictures and technique`() throws {
        let row = try #require(store.exercise("kettlebell_upright_row")), profile = try #require(store.profile(for: row.id))
        #expect(store.catalog.contains(row))
        #expect(profile.roles["shoulders"] == 1 && profile.roles["upperBack"] == 1)
        #expect(profile.frames.count == 2 && !profile.formEn.isEmpty && !profile.formHy.isEmpty)
        let own = ExerciseDefinition(id: "custom-1", en: "Kettlebell upright roll", hy: "Kettlebell upright roll", unit: .reps)
        let match = ExerciseMatcher(candidates: store.builtInExercises, aliases: store.aliases).matches(for: own).first
        #expect(match?.link.target == row && match?.isLikely == true)
    }

    @Test(arguments: [("Plank", "plank", ExerciseUnit.s), ("Kettlebell Pendlay Row", "repdb-pendlay-row", .reps)])
    func `a new name finds the closest exercise and its unit`(name: String, id: String, unit: ExerciseUnit) throws {
        let recognition = store.recognition(except: nil), closest = try #require(recognition.closest(to: [name]))
        #expect(closest.id == id && closest.unit == unit)
        #expect(recognition.similar(to: [name], unit: unit).first?.id == id)
        #expect(store.profiles[id]?.frames.isEmpty == false)
    }

    @Test func `filled in details give way to the next ones unless the user changed them`() {
        let first = ExerciseDetails(muscles: ["lats": 1], unit: .side, picturesOf: "a"), second = ExerciseDetails(muscles: ["quads": 1], unit: .s, picturesOf: "b")
        #expect(first.replacing(first, with: second) == second)
        var changed = first
        changed.muscles = ["core": 1]
        changed.picturesOf = nil
        #expect(changed.replacing(first, with: second) == ExerciseDetails(muscles: ["core": 1], unit: .s, picturesOf: nil))
    }

    @Test func `a repeated tap logs only one set`() throws {
        try startWorkout(sets: 3)
        let first = try #require(model.nextSet)
        model.keepDraft(SetDraft(weight: "40", amount: "8"), for: first.set.id)
        try model.logNextSet(expected: first.set.id)
        try model.logNextSet(expected: first.set.id)
        #expect(store.active?.loggedSets == 1)
        #expect(model.snapshot?.state.loggedSets == 1)
        #expect(model.snapshot?.state.setID == model.nextSet?.set.id.uuidString)
    }

    @Test func `typed values and the rest survive a restart`() throws {
        try startWorkout(sets: 2)
        let first = try #require(model.nextSet)
        model.keepDraft(SetDraft(weight: "40", amount: "8"), for: first.set.id)
        try model.logNextSet()
        let second = try #require(model.nextSet)
        model.keepDraft(SetDraft(weight: "42.5", amount: "6"), for: second.set.id)

        let reopened = WorkoutSessionModel(store: store, timer: RestTimerController(defaults: defaults, asksForAlerts: false), defaults: defaults)
        #expect(reopened.nextSet?.weight == 42.5)
        #expect(reopened.nextSet?.amount == 6)
        #expect(reopened.draft(for: first.set.id) == nil)
        let deadline = try #require(reopened.timer.deadline), original = try #require(model.timer.deadline)
        #expect(abs(deadline.timeIntervalSince(original)) < 1)
        reopened.timer.attach(to: store.active)
        #expect(reopened.timer.deadline != nil)
    }

    @Test func `repeating a workout keeps its exercises, set counts and supersets`() throws {
        let names = store.catalog.filter { $0.unit == .reps }.prefix(3)
        #expect(store.start())
        for exercise in names { #expect(store.change { try $0.addExercise(exercise) }) }
        let first = try #require(store.active?.exercises.first)
        #expect(store.change { try $0.addSet(to: first.id) })
        #expect(store.change { try $0.groupWithNext(first.id) })
        while let next = model.nextSet { #expect(model.log(next.set.id, in: next.exercise.id, weight: 20, amount: 8, rir: nil)) }
        let id = try #require(store.finishActiveWorkout())

        #expect(store.startRepeating(try #require(store.completed.first { $0.id == id })))
        let repeated = try #require(store.active)
        #expect(repeated.exercises.map(\.definition.id) == names.map(\.id))
        #expect(repeated.exercises.map(\.sets.count) == [2, 1, 1])
        #expect(repeated.loggedSets == 0)
        #expect(repeated.exercises[0].groupID != nil && repeated.exercises[0].groupID == repeated.exercises[1].groupID)
        #expect(repeated.exercises[2].groupID == nil)
        #expect(model.nextSet?.weight == 20)
    }

    @Test func `reports when everything is logged`() throws {
        try startWorkout(sets: 1)
        let next = try #require(model.nextSet)
        model.keepDraft(SetDraft(weight: "40", amount: "8"), for: next.set.id)
        try model.logNextSet()
        #expect(throws: WorkoutSessionModel.ActionError.nothingToLog) { try model.logNextSet() }
    }

    @Test func `a round is logged in one step`() throws {
        #expect(store.start())
        for id in ["machine_press", "seated_row"] {
            let exercise = try #require(store.exercise(id))
            #expect(store.change { try $0.addExercise(exercise) })
        }
        let first = try #require(store.active?.exercises.first)
        #expect(model.openRound(from: first.sets[0].id).isEmpty)
        #expect(store.change { try $0.groupWithNext(first.id) })
        let round = model.openRound(from: first.sets[0].id)
        #expect(round.count == 2)
        for next in round { model.keepDraft(SetDraft(weight: "40", amount: "8"), for: next.set.id) }
        model.logRound(from: first.sets[0].id)
        #expect(store.active?.loggedSets == 2)
        #expect(model.nextSet == nil)
        #expect(store.errorMessage == nil)
    }

    private func startHold(_ id: String) throws -> UUID {
        #expect(store.start())
        let exercise = try #require(store.exercise(id))
        #expect(exercise.unit == .s)
        #expect(store.change { try $0.addExercise(exercise) })
        return try #require(store.active?.exercises.first?.sets.first?.id)
    }

    @Test func `a finished hold is logged`() async throws {
        let set = try startHold("plank")
        model.timer.startHold(set, seconds: 1, bothSides: false)
        try await Task.sleep(for: .seconds(1.6))
        #expect(store.active?.exercises[0].sets[0].amount == 1)
        #expect(model.timer.hold == nil)
    }

    @Test func `cardio is logged in minutes with its level, also by the timer`() async throws {
        let bike = "repdb-stationary-bike"
        let set = try startHold(bike)
        #expect(store.change { try $0.addSet(to: $0.exercises[0].id) })
        let exercise = try #require(store.active?.exercises[0])
        #expect(store.measure(of: exercise.definition) == SetMeasure(unit: .s, time: .minutes, level: .level))
        model.keepDraft(SetDraft(amount: "1200", level: "x"), for: set)
        #expect(model.nextSet?.canLog == false, "An unreadable level is not left out in silence")
        model.keepDraft(SetDraft(amount: "1200", level: "8"), for: set)
        #expect(model.nextSet?.detail(.en) == "Set 1 of 2 · 20 min · level 8")
        model.timer.startHold(set, seconds: 1, bothSides: false, isCardio: true)
        try await Task.sleep(for: .seconds(1.6))
        #expect(store.active?.exercises[0].sets[0].amount == 1)
        #expect(store.active?.exercises[0].sets[0].level == 8)
        #expect(model.nextSet?.level == 8, "The next set starts from the same level")
        store.timeUnit(of: exercise.definition)?.wrappedValue = .seconds
        #expect(store.measure(of: exercise.definition).time == .seconds)
        #expect(model.nextSet?.load(.en) == "1 Seconds · level 8")
    }

    @Test func `sets in minutes share a line at the same level`() {
        let minutes = SetMeasure(unit: .s, time: .minutes, level: .incline)
        #expect(minutes.load(weight: nil, amount: 371, level: 6, .en) == "6:11 min · 6% incline")
        #expect(minutes.load(weight: nil, amount: 1200, .en) == "20 min")
        #expect(TrainingLanguage.en.target(sets: 1, low: 600, high: 1200, measure: minutes, bothSides: false) == "1 × 10–20 min")
        #expect(TrainingLanguage.en.target(sets: 3, low: 30, high: 45, measure: SetMeasure(unit: .s), bothSides: true) == "3 × 30–45 s, each side")
    }

    @Test func `a hold for both sides pauses in between and logs the shorter side`() async throws {
        let set = try startHold("side_plank")
        #expect(store.profile(for: "side_plank")?.bothSides == true)
        model.timer.startHold(set, seconds: 3, bothSides: true)
        try await Task.sleep(for: .seconds(1.5))
        model.timer.finishHold()
        #expect(model.timer.hold?.isSwitching == true)
        #expect(model.timer.hold?.firstSide == 1)
        #expect(store.active?.loggedSets == 0)
        // Skips the pause, then holds the second side.
        model.timer.finishHold()
        #expect(model.timer.hold?.isSwitching == false)
        try await Task.sleep(for: .seconds(3.5))
        #expect(store.active?.exercises[0].sets[0].amount == 1)
    }

    @Test func `library exercises are found, trained and kept in the catalog`() throws {
        let extra = try #require(store.exercises(matching: ExerciseFilter(query: "kettlebell"), .en).first { $0.id.hasPrefix("repdb-") })
        #expect(!store.catalog.contains(extra))
        #expect(store.profile(for: extra.id) != nil)
        #expect(store.start())
        #expect(store.change { try $0.addExercise(extra) })
        #expect(store.catalog.contains(extra))
        #expect(!store.library.contains(extra))
    }

    @Test func `an exported workout can be read again`() throws {
        try startWorkout(sets: 1)
        let next = try #require(model.nextSet)
        #expect(model.log(next.set.id, in: next.exercise.id, weight: 40, amount: 8, rir: 2))
        let workout = try #require(store.active)
        let read = try BackupService().preview(ExportFile.workout(workout).contents(), existing: TrainingData(), catalog: store.catalog)
        #expect(read.after.workouts.first?.loggedSets == 1)
        #expect(workout.shareText(.en, store: store).contains("40"))
        #expect(try !ExportFile.exerciseList(store).contents().isEmpty)
    }

    @Test func `the style is logged, offered again and shown on the Lock Screen`() throws {
        try startWorkout(sets: 2)
        let first = try #require(model.nextSet)
        #expect(first.style == .standard)
        model.keepDraft(SetDraft(weight: "50", amount: "12", style: .wide), for: first.set.id)
        #expect(model.nextSet?.detail(.en).contains("Wide") == true)
        try model.logNextSet()
        #expect(store.active?.exercises[0].sets[0].style == .wide)
        #expect(model.nextSet?.style == .wide)
        #expect(model.nextSet?.weight == 50)
        let exercise = try #require(store.active?.exercises[0])
        #expect(model.suggestion(1, of: exercise, style: .single).entry.weight == nil)
        #expect(SetMeasure(unit: .reps).lines(exercise.sets.filter(\.isLogged), .en) == ["Wide · 50 kg × 12"])
    }
}
