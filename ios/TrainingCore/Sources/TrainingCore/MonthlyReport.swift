import Foundation

/// One month of training beside the month before: totals, records, training days, muscles and the most used exercises.
/// Like the weekly review it leaves out stretching sessions, which count neither as a workout nor for a muscle.
public struct MonthlyReport: Equatable, Sendable {
    public enum Measure: String, CaseIterable, Sendable { case workouts, minutes, volume, sets }

    public struct Totals: Equatable, Sendable {
        public var workouts = 0
        public var minutes = 0
        /// Kilograms lifted, warm-ups left out.
        public var volume = 0.0
        public var sets = 0

        public func value(_ measure: Measure) -> Double {
            switch measure {
            case .workouts: Double(workouts)
            case .minutes: Double(minutes)
            case .volume: volume
            case .sets: Double(sets)
            }
        }
    }

    public struct Month: Equatable, Identifiable, Sendable {
        /// First moment of the month.
        public let id: Date
        public let totals: Totals
    }

    /// The six corners of the distribution. Every muscle belongs to one.
    public enum Region: String, CaseIterable, Sendable {
        case back, chest, core, shoulders, arms, legs

        public var muscles: [String] {
            switch self {
            case .back: ["lats", "upperBack", "upperTraps", "lowerBack"]
            case .chest: ["chest"]
            case .core: ["core"]
            case .shoulders: ["shoulders"]
            case .arms: ["biceps", "triceps", "forearms"]
            case .legs: ["quads", "hamstrings", "glutes", "adductors", "calves"]
            }
        }
    }

    public struct Record: Equatable, Sendable {
        public enum Kind: String, CaseIterable, Sendable {
            case weight, estimate
            /// Weight times repetitions of one set.
            case volume
            /// Repetitions, time or distance of an exercise that never had a weight.
            case amount
        }
        public let kind: Kind
        public let style: SetStyle
        public let now: Double
        /// The best before the first record of the month.
        public let before: Double

        public init(kind: Kind, style: SetStyle, now: Double, before: Double) { self.kind = kind; self.style = style; self.now = now; self.before = before }
    }

    public struct RecordedExercise: Equatable, Identifiable, Sendable {
        public var id: String { exercise.id + exercise.unit.rawValue }
        public let exercise: ExerciseDefinition
        public let records: [Record]
    }

    public struct TopExercise: Equatable, Identifiable, Sendable {
        public var id: String { exercise.id + exercise.unit.rawValue }
        public let exercise: ExerciseDefinition
        public let workouts: Int
        public let sets: Int
    }

    /// First moment of the month.
    public let month: Date
    public let totals: Totals
    /// The month before. While the month still runs, only as many of its days as have passed in this one.
    public let before: Totals
    /// How many days of the month before count, or nil for all of them.
    public let comparedDays: Int?
    /// Twelve months in a row that hold this one. They stay the same for neighbouring months, so a chart does not move.
    public let year: [Month]
    /// Exercises with records, the largest gain first.
    public let records: [RecordedExercise]
    /// Starts of the days with a workout.
    public let days: Set<Date>
    /// Weeks in a row with a workout, up to the end of the month or today.
    public let streak: Int
    /// Working sets by muscle. An assisted muscle counts by its share, usually half.
    public let muscles: [String: Double]
    /// Working sets by region. A set counts once, however many muscles of the region it trains.
    public let regions: [Region: Double]
    public let regionsBefore: [Region: Double]
    public let exercises: [TopExercise]

    public var recordCount: Int { records.reduce(0) { $0 + $1.records.count } }

    /// The month to open first: the last one with a workout, so that the first days of a new one show what was done.
    public static func latest(in workouts: [WorkoutSession], now: Date = Date(), calendar: Calendar = .current) -> Date? {
        counted(workouts, now).map(\.startedAt).max().map { start(of: $0, calendar) }
    }

    /// Every month from the first workout to this one.
    public static func months(in workouts: [WorkoutSession], now: Date = Date(), calendar: Calendar = .current) -> [Date] {
        guard let first = counted(workouts, now).map(\.startedAt).min() else { return [] }
        return months(from: start(of: first, calendar), to: start(of: now, calendar), calendar)
    }

    /// `month` is any moment of the month to report.
    public init(month: Date, workouts: [WorkoutSession], profiles: [String: ExerciseProfile], aliases: [String: String] = [:], now: Date = Date(), calendar: Calendar = .current) {
        let finished = Self.counted(workouts, now).sorted { $0.startedAt < $1.startedAt }
        let months = Dictionary(grouping: finished) { Self.start(of: $0.startedAt, calendar) }
        let month = Self.start(of: month, calendar), running = Self.start(of: now, calendar)
        func moved(_ date: Date, _ count: Int) -> Date { calendar.date(byAdding: .month, value: count, to: date) ?? date }
        let previous = moved(month, -1), workoutsNow = months[month] ?? []

        // A month that has just begun would look poor beside a whole one.
        let passed = calendar.component(.day, from: now), length = calendar.range(of: .day, in: .month, for: previous)?.count ?? 31
        comparedDays = month == running && passed < length ? passed : nil
        let limit = comparedDays.flatMap { calendar.date(byAdding: .day, value: $0, to: previous) } ?? month
        let workoutsBefore = (months[previous] ?? []).filter { $0.startedAt < limit }

        self.month = month
        totals = Self.count(workoutsNow)
        before = Self.count(workoutsBefore)
        let distance = calendar.dateComponents([.month], from: month, to: running).month ?? 0
        let last = moved(running, -12 * (max(0, distance) / 12))
        year = Self.months(from: moved(last, -11), to: last, calendar).map { Month(id: $0, totals: Self.count(months[$0] ?? [])) }
        days = Set(workoutsNow.map { calendar.startOfDay(for: $0.startedAt) })
        let end = moved(month, 1)
        streak = Self.streak(finished.map(\.startedAt).filter { $0 < end }, until: min(now, end.addingTimeInterval(-1)), calendar)

        let history = ExerciseHistory(aliases: aliases)
        func profile(_ id: String) -> ExerciseProfile? { profiles[id] ?? profiles[history.canonical(id)] }
        muscles = NextExerciseSuggester(profiles: profiles, aliases: aliases).credits(workoutsNow)
        func regions(_ workouts: [WorkoutSession]) -> [Region: Double] {
            var result: [Region: Double] = [:]
            for exercise in workouts.flatMap(\.exercises) {
                let roles = profile(exercise.definition.id)?.roles ?? [:], sets = exercise.sets.count(where: \.isWorkingSet)
                for region in Region.allCases {
                    let share = region.muscles.compactMap { roles[$0] }.max() ?? 0
                    if share > 0, sets > 0 { result[region, default: 0] += share * Double(sets) }
                }
            }
            return result
        }
        self.regions = regions(workoutsNow)
        regionsBefore = regions(workoutsBefore)
        exercises = Self.top(workoutsNow, history)
        records = Self.records(in: finished.filter { $0.startedAt < end }, from: month, history) { profile($0)?.noEstimate != true }
    }

    // MARK: Counting

    private static func counted(_ workouts: [WorkoutSession], _ now: Date) -> [WorkoutSession] {
        workouts.filter { $0.status == .completed && !$0.isStretching && $0.startedAt <= now }
    }

    private static func start(of date: Date, _ calendar: Calendar) -> Date { calendar.dateInterval(of: .month, for: date)?.start ?? date }

    private static func months(from first: Date, to last: Date, _ calendar: Calendar) -> [Date] {
        var result = [first]
        while let next = result.last.flatMap({ calendar.date(byAdding: .month, value: 1, to: $0) }), next <= last { result.append(next) }
        return result
    }

    private static func count(_ workouts: [WorkoutSession]) -> Totals {
        workouts.reduce(into: Totals()) { totals, workout in
            totals.workouts += 1
            totals.minutes += workout.durationMinutes ?? 0
            totals.volume += WorkoutLogging().volume(workout)
            totals.sets += workout.loggedSets
        }
    }

    /// The week of `until` may still be empty, because it is not over.
    private static func streak(_ dates: [Date], until: Date, _ calendar: Calendar) -> Int {
        var weeks = calendar
        weeks.firstWeekday = 2
        func week(_ date: Date) -> Date { weeks.dateInterval(of: .weekOfYear, for: date)?.start ?? date }
        func before(_ date: Date) -> Date { weeks.date(byAdding: .weekOfYear, value: -1, to: date).map(week) ?? .distantPast }
        let trained = Set(dates.map(week))
        var current = week(until), count = 0
        if !trained.contains(current) { current = before(current) }
        while trained.contains(current) { count += 1; current = before(current) }
        return count
    }

    /// Exercises by how many workouts had them, then by sets.
    private static func top(_ workouts: [WorkoutSession], _ history: ExerciseHistory) -> [TopExercise] {
        var found: [String: (exercise: ExerciseDefinition, workouts: Int, sets: Int)] = [:]
        for workout in workouts {
            let trained = workout.trainedExercises.filter { !Stretching.isStretch($0.definition.id) }
            for (key, entries) in Dictionary(grouping: trained, by: { self.key($0.definition, history) }) {
                let sets = entries.reduce(0) { $0 + $1.sets.count(where: \.isLogged) }
                let last = found[key]
                found[key] = (entries[0].definition, (last?.workouts ?? 0) + 1, (last?.sets ?? 0) + sets)
            }
        }
        return found.values.map { TopExercise(exercise: $0.exercise, workouts: $0.workouts, sets: $0.sets) }
            .sorted { (-$0.workouts, -$0.sets, $0.id) < (-$1.workouts, -$1.sets, $1.id) }
    }

    private static func key(_ exercise: ExerciseDefinition, _ history: ExerciseHistory) -> String { history.canonical(exercise.id) + "·" + exercise.unit.rawValue }

    // MARK: Records

    private struct Series: Hashable { let exercise: String; let style: SetStyle; let kind: Record.Kind }

    /// Goes through all workouts once, oldest first. As during a workout, a record beats an earlier session in the same style.
    private static func records(in workouts: [WorkoutSession], from month: Date, _ history: ExerciseHistory, estimates: (String) -> Bool) -> [RecordedExercise] {
        var best: [Series: Double] = [:], new: [Series: (now: Double, before: Double)] = [:], names: [String: ExerciseDefinition] = [:]
        let weighted = Set(workouts.flatMap(\.exercises).filter { $0.sets.contains { $0.isWorkingSet && ($0.weightKg ?? 0) > 0 } }.map { key($0.definition, history) })
        for workout in workouts {
            var reached: [Series: Double] = [:]
            for exercise in workout.exercises where !Stretching.isStretch(exercise.definition.id) {
                let key = key(exercise.definition, history)
                for (style, sets) in Dictionary(grouping: exercise.sets.filter(\.isWorkingSet), by: \.style) {
                    for (kind, value) in values(of: sets, exercise, isWeighted: weighted.contains(key), estimates: estimates(exercise.definition.id)) {
                        let series = Series(exercise: key, style: style, kind: kind)
                        reached[series] = max(reached[series] ?? 0, value)
                    }
                }
                names[key] = exercise.definition
            }
            for (series, value) in reached {
                if let earlier = best[series], value > earlier + 0.05, workout.startedAt >= month { new[series] = (value, new[series]?.before ?? earlier) }
                best[series] = max(best[series] ?? 0, value)
            }
        }
        func gain(_ exercise: RecordedExercise) -> Double { exercise.records.map { $0.now / $0.before }.max() ?? 0 }
        return Dictionary(grouping: new, by: \.key.exercise).compactMap { key, found -> RecordedExercise? in
            guard let exercise = names[key] else { return nil }
            // One record of a kind is enough: the one in the style that reached most.
            let records = Record.Kind.allCases.compactMap { kind in
                found.filter { $0.key.kind == kind }.max { ($0.value.now, $1.key.style.rawValue) < ($1.value.now, $0.key.style.rawValue) }
                    .map { Record(kind: kind, style: $0.key.style, now: $0.value.now, before: $0.value.before) }
            }
            return RecordedExercise(exercise: exercise, records: records)
        }.sorted { (gain($0), $1.id) > (gain($1), $0.id) }
    }

    private static func values(of sets: [WorkoutSet], _ exercise: WorkoutExercise, isWeighted: Bool, estimates: Bool) -> [(Record.Kind, Double)] {
        var result: [(Record.Kind, Double?)] = []
        if exercise.isRepetitionBased, isWeighted {
            result = [(.weight, sets.compactMap(\.weightKg).max()), (.volume, sets.map(\.volume).max()), (.estimate, estimates ? WorkoutLogging().estimatedMaximum(sets) : nil)]
        } else if !isWeighted { result = [(.amount, sets.compactMap(\.amount).max())] }
        return result.compactMap { kind, value in value.flatMap { $0 > 0 ? (kind, $0) : nil } }
    }
}
