import Foundation

/// A workout planned for a coming day. Its weights are left open: they follow from the workouts done until then.
public struct PlannedDay: Codable, Equatable, Identifiable, Sendable, FocusedWorkout {
    public struct Exercise: Codable, Equatable, Identifiable, Sendable {
        public let id: String
        public var sets: Int
        public let low, high: Double
        public let rir: Int?
        public let rest: Int

        public init(id: String, sets: Int, low: Double, high: Double, rir: Int?, rest: Int) {
            self.id = id; self.sets = sets; self.low = low; self.high = high; self.rir = rir; self.rest = rest
        }

        init(_ exercise: PlannedExercise) {
            self.init(id: exercise.id, sets: exercise.sets, low: exercise.low, high: exercise.high, rir: exercise.rir, rest: exercise.rest)
        }

        /// An exercise from another AI. Its weight is left out, and its sets stay within what the day's page can show.
        public init(imported exercise: PlannedExercise) {
            self.init(exercise)
            sets = min(Self.mostSets, max(1, exercise.sets))
        }

        public static let mostSets = 8

        func renamed(_ id: String) -> Exercise { Exercise(id: id, sets: sets, low: low, high: high, rir: rir, rest: rest) }

        /// An exercise the user adds: the ranges the planner uses for most.
        public init(added definition: ExerciseDefinition) {
            if Stretching.isStretch(definition.id), definition.unit == .s { self.init(Stretching.item(definition.id)); return }
            if Cardio.contains(definition.id), definition.unit == .s {
                self.init(id: definition.id, sets: 1, low: 600, high: 1200, rir: nil, rest: 90)
                return
            }
            let isTimed = definition.unit == .s
            self.init(id: definition.id, sets: 2, low: isTimed ? 20 : 8, high: isTimed ? 40 : 12, rir: isTimed ? nil : 2, rest: 90)
        }
    }

    public var id: String { day }
    /// The calendar day, as `yyyy-MM-dd`.
    public var day: String
    /// Nothing but these groups. Empty means the whole body.
    public var groups: [TrainingPreferences.Priority]
    public var minutes: Int
    public var stretching: Bool?
    public var exercises: [Exercise]

    public init(day: String, groups: [TrainingPreferences.Priority] = [], minutes: Int, isStretching: Bool = false, exercises: [Exercise] = []) {
        self.day = day; self.groups = groups; self.minutes = minutes; stretching = isStretching ? true : nil; self.exercises = exercises
    }

    /// The exercises without weights, for showing them.
    public var plan: WorkoutPlan {
        WorkoutPlan(items: exercises.map {
            PlannedExercise(id: $0.id, sets: $0.sets, low: $0.low, high: $0.high, rir: $0.rir, rest: $0.rest, load: nil, amount: $0.low, amounts: nil, reason: "planned", style: nil)
        })
    }
}

public extension TrainingData {
    private static var plannedCollection: String { "planned" }

    /// Every planned day, oldest first.
    var plannedDays: [PlannedDay] {
        records(Self.plannedCollection).values.compactMap { record in
            try? JSONDecoder().decode(PlannedDay.self, from: JSONEncoder().encode(record))
        }.sorted { $0.day < $1.day }
    }

    func plannedDay(on day: String) -> PlannedDay? {
        records(Self.plannedCollection)[day].flatMap { try? JSONDecoder().decode(PlannedDay.self, from: JSONEncoder().encode($0)) }
    }

    /// Whether a workout was finished on that day. Stretching is none.
    func trained(on day: String) -> Bool { finished(on: day, stretching: false) }

    /// Whether what was planned for a day was done: a stretching day by stretching, another by a workout.
    func isDone(_ planned: PlannedDay) -> Bool { finished(on: planned.day, stretching: planned.isStretching) }

    private func finished(on day: String, stretching: Bool) -> Bool {
        guard let date = MetricService.date(day) else { return false }
        return workouts.contains { $0.status == .completed && $0.isStretching == stretching && Calendar.current.isDate($0.startedAt, inSameDayAs: date) }
    }

    /// Planned workouts of the past week that were not done.
    func missedDays(now: Date = Date()) -> [PlannedDay] {
        let today = MetricService.day(now), first = Self.weekBefore(now)
        return plannedDays.filter { $0.day < today && $0.day >= first && !isDone($0) }
    }

    /// The first of the coming two weeks' days with nothing planned. Today counts until a workout starts.
    func nextFreeDay(now: Date = Date()) -> String? {
        let hasWorkout = workouts.contains { !$0.isStretching && ($0.status == .active || Calendar.current.isDate($0.startedAt, inSameDayAs: now)) }
        let planned = Set(plannedDays.map(\.day))
        return ((hasWorkout ? 1 : 0)..<14).lazy
            .compactMap { Calendar.current.date(byAdding: .day, value: $0, to: now).map { MetricService.day($0) } }
            .first { !planned.contains($0) }
    }

    /// Stores the day and forgets those older than a week.
    mutating func setPlannedDay(_ planned: PlannedDay, now: Date = Date()) throws {
        let record = try JSONDecoder().decode(JSONValue.self, from: JSONEncoder().encode(planned))
        setRecord(record, id: planned.day, collection: Self.plannedCollection)
        let first = Self.weekBefore(now)
        for day in records(Self.plannedCollection).keys where day < first { removePlannedDay(day) }
    }

    mutating func removePlannedDay(_ day: String) { setRecord(nil, id: day, collection: Self.plannedCollection) }

    /// Moves a planned workout. When the other day has one too, they change places.
    mutating func movePlannedDay(_ day: String, to other: String, now: Date = Date()) throws {
        guard day != other, var moved = plannedDay(on: day) else { return }
        let displaced = plannedDay(on: other)
        removePlannedDay(day)
        moved.day = other
        try setPlannedDay(moved, now: now)
        // A missed day is over, so nothing moves back to it.
        if var displaced, day >= MetricService.day(now) { displaced.day = day; try setPlannedDay(displaced, now: now) }
    }

    private static func weekBefore(_ now: Date) -> String {
        MetricService.day(Calendar.current.date(byAdding: .day, value: -7, to: now) ?? now)
    }
}

/// Chooses exercises for coming days with the usual planner, as if the workouts planned before them were done.
public struct WeekPlanner: Sendable {
    private let planner: any WorkoutPlanning
    private let calendar = Calendar.current

    public init(planner: any WorkoutPlanning = SharedWorkoutPlanner()) { self.planner = planner }

    /// Up to three days train the whole body. With more, halves alternate, so each still gets a rest and two days a week.
    static func split(_ count: Int) -> [[TrainingPreferences.Priority]] {
        switch count {
        case ...3: Array(repeating: [], count: max(0, count))
        case 5: [TrainingPreferences.Priority.upperBody, TrainingPreferences.Priority.lowerBody, [], TrainingPreferences.Priority.upperBody, TrainingPreferences.Priority.lowerBody]
        default: (0..<count).map { $0.isMultiple(of: 2) ? TrainingPreferences.Priority.upperBody : TrainingPreferences.Priority.lowerBody }
        }
    }

    /// The days a week still needs, without exercises: from today, or from tomorrow after a workout today. Days the user
    /// planned stay as they are and count towards the number.
    public func openDays(_ data: TrainingData, now: Date = Date()) -> [PlannedDay] {
        let preferences = data.trainingPreferences, count = min(6, max(1, preferences.days))
        let startsToday = !data.workouts.contains { !$0.isStretching && calendar.isDate($0.startedAt, inSameDayAs: now) }
        let week = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0 + (startsToday ? 0 : 1), to: now).map(MetricService.day) }
        let planned = data.plannedDays.filter { week.contains($0.day) }
        let taken = Set(planned.filter { !$0.isStretching }.map(\.day)), stretching = Set(planned.filter(\.isStretching).map(\.day))
        let slots = Self.split(count).enumerated().map { (day: week[$0.offset * 7 / count], groups: $0.element) }
        // Stretching is no workout of the week. One that fell on such a day moves to the next free one.
        var free = week.filter { day in !taken.contains(day) && !stretching.contains(day) && !slots.contains { $0.day == day } }
        return slots.filter { !taken.contains($0.day) }.compactMap { slot -> PlannedDay? in
            var day = slot.day
            if stretching.contains(day) {
                guard let next = free.firstIndex(where: { $0 > day }) else { return nil }
                day = free.remove(at: next)
            }
            return PlannedDay(day: day, groups: slot.groups, minutes: preferences.minutes)
        }.prefix(max(0, count - taken.count)).sorted { $0.day < $1.day }
    }

    public func fillWeek(_ data: TrainingData, exercises: [String: ExerciseDefinition], now: Date = Date()) throws -> TrainingData {
        var result = data
        for var planned in openDays(data, now: now) {
            planned.exercises = try suggest(for: planned, data: result, exercises: exercises, now: now)
            try result.setPlannedDay(planned, now: now)
        }
        return result
    }

    /// Exercises for the muscles and the time of that day, or of a routine.
    public func suggest(for planned: PlannedDay, isRoutine: Bool = false, data: TrainingData, exercises: [String: ExerciseDefinition], now: Date = Date()) throws -> [PlannedDay.Exercise] {
        let basis = try basis(for: planned, isRoutine: isRoutine, data: data, exercises: exercises, now: now)
        return try planner.plan(data: basis.data, checkIn: basis.checkIn, now: basis.moment).items.map { PlannedDay.Exercise($0) }
    }

    /// What a language model is asked for a planned day, and how its answer becomes that day's exercises.
    public struct Request: Sendable {
        public let prompt: String
        let plan: WorkoutPlan
        let minutes: Int

        public func exercises(picks: [Int]) -> [PlannedDay.Exercise] {
            AIWorkout.assemble(picks: picks, from: plan, minutes: minutes).items.map { PlannedDay.Exercise($0) }
        }
    }

    public func request(for planned: PlannedDay, isRoutine: Bool = false, data: TrainingData, exercises: [String: ExerciseDefinition], now: Date = Date()) throws -> Request {
        var basis = try basis(for: planned, isRoutine: isRoutine, data: data, exercises: exercises, now: now)
        basis.checkIn.pool = true
        let plan = try planner.plan(data: basis.data, checkIn: basis.checkIn, now: basis.moment)
        let expected = Set(basis.data.workouts.map(\.id)).subtracting(data.workouts.map(\.id))
        return Request(prompt: AIWorkout.prompt(plan: plan, data: basis.data, checkIn: basis.checkIn, planned: expected, isRoutine: isRoutine, name: { exercises[$0]?.en ?? $0 }, now: basis.moment),
                       plan: plan, minutes: planned.minutes)
    }

    /// The day as the planner sees it: the choices for it, its evening, and the history expected by then.
    /// A routine is chosen apart from what the last days trained, because it is for weeks.
    private func basis(for planned: PlannedDay, isRoutine: Bool, data: TrainingData, exercises: [String: ExerciseDefinition], now: Date) throws -> (data: TrainingData, checkIn: WorkoutCheckIn, moment: Date) {
        var checkIn = WorkoutCheckIn(minutes: planned.minutes)
        if !planned.groups.isEmpty {
            checkIn.targets = planned.groups.flatMap(\.muscles)
            checkIn.onlyTargets = true
        }
        checkIn.stretching = planned.stretching
        if isRoutine { return (data.withoutLastWeek(now: now), checkIn, now) }
        let moment = planned.day == MetricService.day(now) ? now : Self.evening(planned.day) ?? now
        return (try Self.expecting(data, before: planned.day, exercises: exercises, now: now), checkIn, moment)
    }

    private static func evening(_ day: String) -> Date? {
        MetricService.date(day).flatMap { Calendar.current.date(byAdding: .hour, value: 18, to: $0) }
    }

    /// The history with the workouts planned until that day added as done, so their muscles count as trained.
    static func expecting(_ data: TrainingData, before day: String, exercises: [String: ExerciseDefinition], now: Date) throws -> TrainingData {
        let today = MetricService.day(now)
        var result = data
        for planned in data.plannedDays where planned.day >= today && planned.day < day && !planned.isStretching && !data.isDone(planned) {
            guard let end = planned.day == today ? now : evening(planned.day) else { continue }
            let start = end.addingTimeInterval(-3600)
            var workout = WorkoutSession(startedAt: start)
            for item in planned.exercises {
                guard let definition = exercises[item.id] else { continue }
                try workout.addExercise(definition, at: start)
                guard let added = workout.exercises.last else { continue }
                for _ in 1..<max(1, item.sets) { try workout.addSet(to: added.id, at: start) }
                // The planner looks at what is trained and how hard. No weight from here is kept.
                for set in workout.exercises.last?.sets ?? [] {
                    try workout.logSet(exerciseID: added.id, setID: set.id, weightKg: definition.unit.needsWeight ? 20 : nil, amount: item.low,
                                       rir: item.rir.map { min(4, max(0, $0)) }, at: start)
                }
            }
            guard workout.loggedSets > 0 else { continue }
            try workout.finish(at: end)
            result.workouts.append(workout)
        }
        return result
    }
}
