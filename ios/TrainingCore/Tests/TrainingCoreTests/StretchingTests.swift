import Foundation
import Testing
@testable import TrainingCore

struct StretchingTests {
    private let now = Date(timeIntervalSince1970: 1_798_459_200)
    private let planner = SharedWorkoutPlanner()
    private func checkIn(_ minutes: Int, _ groups: [TrainingPreferences.Priority] = [], pool: Bool = false) -> WorkoutCheckIn {
        var checkIn = WorkoutCheckIn(minutes: minutes)
        checkIn.stretching = true
        checkIn.targets = groups.isEmpty ? nil : groups.flatMap(\.muscles)
        checkIn.pool = pool ? true : nil
        return checkIn
    }
    private func muscles(_ plan: WorkoutPlan) -> Set<String> { Set(plan.items.flatMap { Stretching.muscles(of: $0.id).keys }) }
    private func session(_ id: String, daysAgo: Double, unit: ExerciseUnit = .s) throws -> WorkoutSession {
        let start = now.addingTimeInterval(-daysAgo * 86_400)
        var workout = WorkoutSession(startedAt: start)
        workout.exercises = [WorkoutExercise(definition: ExerciseDefinition(id: id, en: id, hy: id, unit: unit), sets: [WorkoutSet(weight: unit == .s ? nil : 60, amount: 30, rir: nil, loggedAt: start)])]
        try workout.finish(at: start.addingTimeInterval(900))
        return workout
    }

    @Test(arguments: [10, 15, 20, 30]) func aSessionFillsItsTimeWithStretches(minutes: Int) throws {
        let plan = try planner.plan(data: TrainingData(), checkIn: checkIn(minutes), now: now)
        #expect(plan.isStretching)
        #expect((minutes - 3...minutes).contains(plan.minutes))
        #expect(Set(plan.items.map(\.id)).count == plan.items.count)
        #expect(plan.items.allSatisfy { $0.low == 30 && $0.rest == 10 && $0.load == nil && $0.rir == nil })
    }

    @Test func aQuarterOfAnHourReachesTheWholeBody() throws {
        let reached = muscles(try planner.plan(data: TrainingData(), checkIn: checkIn(15), now: now))
        #expect(reached.isSuperset(of: ["chest", "lats", "shoulders", "quads", "hamstrings", "glutes", "calves", "lowerBack"]))
    }

    @Test(arguments: TrainingPreferences.Priority.allCases) func everyGroupHasStretches(group: TrainingPreferences.Priority) throws {
        let plan = try planner.plan(data: TrainingData(), checkIn: checkIn(10, [group]), now: now)
        // Nothing isolates the biceps, but the arms have another muscle.
        #expect(!plan.items.isEmpty)
        #expect(plan.items.allSatisfy { !Set(group.muscles).isDisjoint(with: Stretching.muscles(of: $0.id).keys) })
    }

    @Test func choicesOfTheUserAreFollowed() throws {
        var data = TrainingData(), preferences = data.trainingPreferences
        preferences.exclude("Pigeon Stretch")
        data.setExerciseLists(of: preferences)
        var asked = checkIn(30)
        asked.sore = ["calves"]
        let plan = try planner.plan(data: data, checkIn: asked, now: now)
        #expect(!plan.items.contains { $0.id == "repdb-pigeon-stretch" || Stretching.muscles(of: $0.id)["calves"] == 1 })
        asked = checkIn(10)
        let first = try planner.plan(data: data, checkIn: asked, now: now)
        let swap = try #require(first.items.first { first.alternatives?[$0.id]?.isEmpty == false }), other = try #require(first.alternatives?[swap.id]?.first)
        asked.swaps = [swap.id: other]
        let second = try planner.plan(data: data, checkIn: asked, now: now)
        #expect(second.items.contains { $0.id == other } && !second.items.contains { $0.id == swap.id })
        #expect(second.originals?[other] == swap.id)
    }

    @Test func aModelChoosesAmongStretchesWithinTheTime() throws {
        let data = TrainingData(workouts: [try session("bench", daysAgo: 1, unit: .reps)]), asked = checkIn(10, pool: true)
        let plan = try planner.plan(data: data, checkIn: asked, now: now)
        let prompt = AIWorkout.prompt(plan: plan, data: data, checkIn: asked, name: { $0 }, now: now)
        #expect(prompt.contains("Stretch the whole body") && prompt.contains("last two days: bench") && !prompt.contains("Goal:"))
        #expect(AIWorkout.instructions(rules: "Lift.", isStretching: true).contains("Lift.") == false)
        let made = AIWorkout.assemble(picks: [22, 22, 99, 21], from: plan, minutes: 10)
        #expect(made.isStretching && made.minutes <= 10)
        #expect(made.items.contains { $0.id == plan.candidates?[21].exercise.id } && made.items.contains { $0.id == plan.candidates?[20].exercise.id })
    }

    @Test func plannedDaysAndRoutinesKeepTheirStretching() throws {
        var routine = OwnRoutine(name: "Evening", minutes: 60)
        routine.setFocus(WorkoutFocus(groups: [.legs], isStretching: true), usualMinutes: 60)
        #expect(routine.minutes == Stretching.usualMinutes && routine.isStretching)
        let outline = PlannedDay(day: MetricService.day(now), groups: routine.groups, minutes: routine.minutes, isStretching: true)
        routine.exercises = try WeekPlanner().suggest(for: outline, isRoutine: true, data: TrainingData(), exercises: [:], now: now)
        var data = TrainingData()
        try data.setRoutine(routine)
        #expect(data.ownRoutines == [routine])
        let plan = WorkoutRoutine.own(in: data, known: Set(Stretching.plannedIDs), now: now)[0].plan
        #expect(plan.isStretching && plan.minutes <= 15 && plan.items.map(\.sets) == routine.exercises.map(\.sets))
        routine.setFocus(WorkoutFocus(), usualMinutes: 60)
        #expect(routine.minutes == 60 && routine.stretching == nil)
    }

    @Test func stretchingAndTrainingArePrescribedTogether() throws {
        let bench = PlannedDay.Exercise(id: "bench", sets: 3, low: 8, high: 12, rir: 2, rest: 120)
        let calf = PlannedDay.Exercise(Stretching.item("repdb-standing-calf-stretch"))
        let items = try planner.prescribe([calf, bench, calf], data: TrainingData(), now: now)
        #expect(items.map(\.id) == [calf.id, "bench", calf.id] && items[1].sets == 3 && items[0].amount == 30)
    }

    @Test func stretchingIsNoWorkoutOfTheWeek() throws {
        let stretch = try session("repdb-cat-stretch", daysAgo: 1), day = MetricService.day(stretch.startedAt)
        var data = TrainingData(workouts: [stretch])
        #expect(stretch.isStretching && !data.trained(on: day))
        #expect(data.isDone(PlannedDay(day: day, minutes: 15, isStretching: true)) && !data.isDone(PlannedDay(day: day, minutes: 60)))
        #expect(WeeklyReview(data: data, profiles: [:], now: now).week.workouts == 0)
        #expect(HealthExchange.changes(in: data, since: .distantPast, sent: [:]).save.map(\.isStretching) == [true])
        var preferences = data.trainingPreferences
        preferences.start = now.addingTimeInterval(-3 * 86_400)
        data.setTrainingPreferences(preferences)
        #expect(try SharedTrainingDashboard().dashboard(data: data, now: now).program?.completed == 0)
        data.workouts.append(try session("bench", daysAgo: 1, unit: .reps))
        #expect(try SharedTrainingDashboard().dashboard(data: data, now: now).program?.completed == 1)
    }

    @Test func aStretchingDayDoesNotTakeAWorkoutsPlace() throws {
        let planner = WeekPlanner(), open = planner.openDays(TrainingData(), now: now)
        var data = TrainingData()
        try data.setPlannedDay(PlannedDay(day: open[0].day, minutes: 15, isStretching: true), now: now)
        let left = planner.openDays(data, now: now)
        #expect(left.count == open.count && !left.contains { $0.day == open[0].day })
        #expect(Set(left.map(\.day)).count == left.count)
    }

    @Test func anotherAIIsAskedForStretches() {
        var asked = checkIn(15, [.legs])
        asked.energy = "high"
        let text = SessionExchange.briefing(data: TrainingData(), exercises: [], for: .now(asked), now: now) { _ in [] }
        #expect(text.contains("- Train: stretching without strength exercises") && text.contains("only quads, hamstrings") && !text.contains("Effort: hard"))
        #expect(SessionExchange.Ask.now(asked).includesStretching && !SessionExchange.Ask.now(nil).includesStretching)
    }
}
