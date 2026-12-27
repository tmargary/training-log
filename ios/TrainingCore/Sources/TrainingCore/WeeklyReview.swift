import Foundation

/// The seven days up to today beside the seven before, and what stands out in them. Every number is counted here. A
/// language model may only choose among the insights and put them into words.
public struct WeeklyReview: Equatable, Sendable {
    public struct Week: Equatable, Sendable {
        public let workouts: Int
        public let sets: Int
        /// Kilograms lifted, warm-ups left out.
        public let volume: Double
    }

    public enum Insight: Equatable, Sendable {
        /// The largest gain in estimated maximum, and how many exercises had one.
        case record(ExerciseDefinition, now: Double, before: Double, count: Int)
        /// Whole days since the last workout.
        case pause(days: Int)
        case sets(now: Int, before: Int)
        /// The muscle furthest from its weekly sets.
        case short(muscle: String, sets: Int, target: Int)
        /// Average hours, and how many nights were shorter than seven.
        case sleep(hours: Double, short: Int, nights: Int)
        /// Average body weight against the week before.
        case weight(change: Double)
        /// Average repetitions left in reserve.
        case effort(reserve: Double)
    }

    public let day: String
    public let week: Week
    public let before: Week
    /// The most telling first.
    public let insights: [Insight]

    private static let enoughSleep = 7.0
    /// Muscles that a week should reach whatever the split. The smaller ones work along.
    private static let mainMuscles = ["chest", "lats", "shoulders", "quads", "hamstrings", "glutes"]

    /// `isDeload` keeps a week that is meant to be light from being called short.
    public init(data: TrainingData, profiles: [String: ExerciseProfile], aliases: [String: String] = [:], isDeload: Bool = false, now: Date = Date(), calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        func start(_ daysAgo: Int) -> Date { calendar.date(byAdding: .day, value: -daysAgo, to: today) ?? today }
        let finished = data.workouts.filter { $0.status == .completed && !$0.isStretching && $0.startedAt <= now }
        // Full days back from now, as on the body map, so that both tell the same.
        func age(_ workout: WorkoutSession) -> Double { now.timeIntervalSince(workout.startedAt) / 86_400 }
        let recent = finished.filter { age($0) < 7 }, earlier = finished.filter { (7..<14).contains(age($0)) }
        day = MetricService.day(now)
        week = Self.count(recent)
        before = Self.count(earlier)

        var found = [Self.record(in: recent, all: finished, aliases: aliases)]
        if recent.isEmpty, let last = finished.map(\.startedAt).max() {
            found.append(.pause(days: calendar.dateComponents([.day], from: calendar.startOfDay(for: last), to: today).day ?? 0))
        }
        // The workout under way may be training just that muscle.
        if !recent.isEmpty, !isDeload, !data.workouts.contains(where: { $0.status == .active }) {
            let credits = NextExerciseSuggester(profiles: profiles, aliases: aliases).credits(recent)
            let priorities = data.trainingPreferences.priorities.flatMap(\.muscles).sorted()
            let target = NextExerciseSuggester.weeklyTarget
            // A muscle the user gave priority comes first among equally short ones.
            let muscles = priorities + Self.mainMuscles.filter { !priorities.contains($0) }
            if let muscle = muscles.min(by: { credits[$0, default: 0] < credits[$1, default: 0] }), credits[muscle, default: 0].rounded() < Double(target) {
                found.append(.short(muscle: muscle, sets: Int(credits[muscle, default: 0].rounded()), target: target))
            }
        }
        let first = MetricService.day(start(6)), firstBefore = MetricService.day(start(13)), last = day
        let nights = data.series(.sleep, field: "hours").filter { $0.day >= first && $0.day <= last }.map(\.value)
        if nights.count >= 3 { found.append(.sleep(hours: Self.average(nights), short: nights.count { $0 < Self.enoughSleep }, nights: nights.count)) }
        if !recent.isEmpty, before.sets > 0, week.sets != before.sets { found.append(.sets(now: week.sets, before: before.sets)) }
        let weights = data.series(.weights, field: "kg")
        let new = weights.filter { $0.day >= first && $0.day <= last }.map(\.value), old = weights.filter { $0.day >= firstBefore && $0.day < first }.map(\.value)
        // One weigh-in says little: weight moves by a kilogram within a day.
        if new.count >= 2, old.count >= 2 { found.append(.weight(change: Self.average(new) - Self.average(old))) }
        let reserves = recent.flatMap(\.exercises).flatMap(\.sets).filter(\.isWorkingSet).compactMap(\.rir).map(Double.init)
        if reserves.count >= 5 { found.append(.effort(reserve: Self.average(reserves))) }
        insights = found.compactMap(\.self)
    }

    private static func average(_ values: [Double]) -> Double { values.reduce(0, +) / Double(max(1, values.count)) }

    private static func count(_ workouts: [WorkoutSession]) -> Week {
        Week(workouts: workouts.count, sets: workouts.reduce(0) { $0 + $1.loggedSets }, volume: workouts.flatMap(\.exercises).flatMap(\.sets).reduce(0) { $0 + $1.volume })
    }

    private static func record(in recent: [WorkoutSession], all: [WorkoutSession], aliases: [String: String]) -> Insight? {
        let history = ExerciseHistory(aliases: aliases), rules = WorkoutLogging()
        var gains: [String: (exercise: ExerciseDefinition, now: Double, before: Double)] = [:]
        for workout in recent.sorted(by: { $0.startedAt < $1.startedAt }) {
            for exercise in workout.exercises {
                let earlier = history.sessions(of: exercise.definition, in: all.filter { $0.startedAt < workout.startedAt })
                guard let record = rules.record(of: exercise, earlier: earlier) else { continue }
                let id = history.canonical(exercise.definition.id)
                gains[id] = (exercise.definition, record.now, gains[id]?.before ?? record.previous)
            }
        }
        return gains.values.max { ($0.now / $0.before, $1.exercise.id) < ($1.now / $1.before, $0.exercise.id) }
            .map { .record($0.exercise, now: $0.now, before: $0.before, count: gains.count) }
    }

    // MARK: With a language model

    public static let instructions = """
    You are a strength coach who reviews a trainee's last seven days. You get numbered facts.
    Write one or two short, plain sentences to the trainee: what went well and what to do next. \
    Use only these facts. Never add numbers, exercises or health advice of your own.
    """
    private static let longestText = 280

    /// The facts by number, as the model gets them. It names the day, so every day has its own answer.
    public func prompt(facts: [String], goal: String) -> String {
        "Date: \(day). Goal: \(goal).\n" + facts.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
    }

    /// The model's sentences, or nil when they are too long or name a number that is in none of the facts.
    public static func checked(_ text: String, against facts: [String]) -> String? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.count <= longestText, numbers(in: text).isSubset(of: numbers(in: facts.joined(separator: "\n"))) else { return nil }
        return text
    }

    private static func numbers(in text: String) -> Set<Double> {
        Set(text.matches(of: /\d+(?:[.,]\d+)*/).compactMap { match in
            // A comma groups thousands in English text.
            Double(match.output.replacingOccurrences(of: ",", with: ""))
        })
    }
}

public extension TrainingData {
    /// The training goal in the words a language model is told.
    var goalForModel: String { AIWorkout.goal(of: self) }
}
