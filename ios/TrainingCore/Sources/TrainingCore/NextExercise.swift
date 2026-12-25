import Foundation

/// Ranks what to do next in a running workout. It weighs what the week still lacks, what today already tired,
/// how far the workout is, and what the user usually does after what.
public struct NextExerciseSuggester: Sendable {
    public enum Stage: Sendable { case start, middle, end }

    /// The main thing that speaks for a suggestion.
    public enum Reason: Equatable, Sendable {
        /// Usually comes right after this exercise.
        case follows(ExerciseDefinition)
        /// Usually done in the same workout as today's exercises.
        case usualToday
        /// A muscle the user gave priority.
        case target(String)
        case bigWhileFresh
        case lightFinisher
        /// The muscle's sets over the last seven days, of the weekly target.
        case muscleNeeds(String, sets: Int)
        case fitsToday
    }

    public struct Suggestion: Identifiable, Sendable {
        public var id: String { exercise.id }
        public let exercise: ExerciseDefinition
        public let reason: Reason
        let score: Double
    }

    public static let weeklyTarget = 10
    /// Sets of a whole workout, until the user's own history tells.
    private static let usualSets = 18

    private let profiles: [String: ExerciseProfile]
    private let history: ExerciseHistory

    public init(profiles: [String: ExerciseProfile], aliases: [String: String] = [:]) {
        self.profiles = profiles
        history = ExerciseHistory(aliases: aliases)
    }

    /// How far the workout is, by the clock or by the sets, whichever says more.
    public func stage(of session: WorkoutSession, in data: TrainingData, now: Date = Date()) -> Stage {
        let finished = data.workouts.filter { $0.status == .completed }.sorted { $0.startedAt > $1.startedAt }.prefix(10)
        let counts = finished.map(\.loggedSets).filter { $0 > 0 }.sorted()
        let typical = counts.isEmpty ? Self.usualSets : counts[counts.count / 2]
        let elapsed = now.timeIntervalSince(session.startedAt) / 60
        // A workout left open for hours says nothing by its clock.
        let byClock = elapsed > 240 ? 0 : elapsed / Double(data.trainingPreferences.minutes)
        let progress = max(byClock, Double(session.loggedSets) / Double(max(typical, 1)))
        return progress < 0.35 ? .start : progress < 0.7 ? .middle : .end
    }

    public func suggestions(from candidates: [ExerciseDefinition], session: WorkoutSession, data: TrainingData,
                            now: Date = Date(), limit: Int = 5) -> [Suggestion] {
        let stage = stage(of: session, in: data, now: now)
        let past = data.workouts.filter { $0.status == .completed && $0.id != session.id }
        let week = credits(past.filter { now.timeIntervalSince($0.startedAt) < 7 * 86_400 })
        let lastTwoDays = credits(past.filter { now.timeIntervalSince($0.startedAt) < 2 * 86_400 })
        let today = plannedCredits(session)

        let done = session.exercises.map { history.canonical($0.definition.id) }
        let doneSet = Set(done)
        let todayProfiles = done.compactMap { profiles[$0] }
        let patterns = todayProfiles.map(\.pattern).filter { !$0.isEmpty }
        let areas = Set(todayProfiles.map(\.area).filter { !$0.isEmpty && $0 != "core" })
        let hasHeavyHinge = todayProfiles.contains { $0.pattern == "hinge" && $0.demand >= 3 }
        let lastPattern = todayProfiles.last?.pattern ?? ""

        // What went together before.
        let sequences = past.map { workout in workout.exercises.filter { $0.sets.contains(where: \.isLogged) }.map { history.canonical($0.definition.id) } }
            .filter { !$0.isEmpty }
        let similar = sequences.filter { !doneSet.isDisjoint(with: $0) }
        var followers: [String: Int] = [:], followed = 0
        for sequence in sequences {
            guard let last = done.last else {
                followed += 1
                followers[sequence[0], default: 0] += 1
                continue
            }
            guard let index = sequence.firstIndex(of: last) else { continue }
            followed += 1
            if index + 1 < sequence.count { followers[sequence[index + 1], default: 0] += 1 }
        }
        let recently = past.filter { now.timeIntervalSince($0.startedAt) < 90 * 86_400 }
            .flatMap { workout in Set(workout.exercises.filter { $0.sets.contains(where: \.isLogged) }.map { history.canonical($0.definition.id) }) }
        let familiarity = Dictionary(recently.map { ($0, 1) }, uniquingKeysWith: +)
        let everDone = Set(sequences.flatMap { $0 })
        let preferences = data.trainingPreferences

        // Priority muscles are wanted whatever the week already holds.
        let targets = Set(preferences.priorities.flatMap(\.muscles))

        var seen = doneSet
        let scored: [Suggestion] = candidates.compactMap { exercise -> Suggestion? in
            let id = history.canonical(exercise.id)
            guard let profile = profiles[exercise.id] ?? profiles[id], !profile.roles.isEmpty, seen.insert(id).inserted,
                  everDone.contains(id) || Self.isAvailable(profile, with: preferences.equipment) else { return nil }
            let frequency = data.suggestionFrequency(of: exercise)
            guard frequency != .never else { return nil }

            let primary = profile.roles.filter { $0.value >= 1 }.keys.sorted()
            func average(_ value: (String) -> Double) -> Double { primary.isEmpty ? 0 : primary.map(value).reduce(0, +) / Double(primary.count) }
            let target = Double(Self.weeklyTarget)
            let total = profile.roles.values.reduce(0, +)
            var lacking = 0.0
            for (muscle, share) in profile.roles {
                let missing = max(0, target - week[muscle, default: 0] - today[muscle, default: 0])
                lacking += share * missing / target
            }
            let targetMuscle = primary.first(where: targets.contains)
            let need = targetMuscle == nil ? lacking / total : 1
            var score = 2.5 * need
            // A priority muscle takes about twice the sets before it counts as tired.
            let room = targetMuscle == nil ? 8.0 : 16.0
            score -= 2.5 * average { min(1, today[$0, default: 0] / room) }
            score -= 1.5 * average { min(1, lastTwoDays[$0, default: 0] / room) }
            if targetMuscle != nil { score += 2.5 }

            // Heavy lifts belong to the start, small ones to the end.
            let demand = Self.demand(profile)
            score += 1.6 * Self.fit(demand: demand, stage)
            if stage == .end, ["trunk", "calves", "forearms"].contains(profile.pattern) { score += 0.4 }

            if !profile.pattern.isEmpty { score -= (targetMuscle == nil ? 1.2 : 0.5) * Double(min(2, patterns.filter { $0 == profile.pattern }.count)) }
            if !areas.isEmpty, profile.area != "core", !profile.area.isEmpty { score += areas.contains(profile.area) ? 0.6 : -0.8 }
            if hasHeavyHinge, demand >= 3, profile.roles["lowerBack", default: 0] > 0 || profile.pattern == "hinge" { score -= 1.2 }
            if Self.opposites[lastPattern]?.contains(profile.pattern) == true { score += 0.5 }

            // One earlier workout is chance, not a habit.
            let after = followers[id, default: 0] >= 2 ? Double(followers[id, default: 0]) / Double(followed) : 0
            let together = similar.filter { $0.contains(id) }.count
            let company = together >= 2 ? Double(together) / Double(similar.count) : 0
            score += 2 * after + 1.2 * company
            let times = familiarity[id, default: 0]
            score += times > 0 ? 0.8 * min(1, Double(times) / 4) : everDone.contains(id) ? 0 : -0.6
            if frequency == .less { score -= 1.5 }

            let neediest = primary.min { week[$0, default: 0] + today[$0, default: 0] < week[$1, default: 0] + today[$1, default: 0] }
            let reason: Reason
            if after >= 0.4, let last = session.exercises.last?.definition { reason = .follows(last) }
            else if let targetMuscle { reason = .target(targetMuscle) }
            else if stage == .end, demand == 1 { reason = .lightFinisher }
            else if stage == .start, demand >= 2 { reason = .bigWhileFresh }
            else if let neediest, week[neediest, default: 0] + today[neediest, default: 0] < target / 2 {
                reason = .muscleNeeds(neediest, sets: Int(week[neediest, default: 0] + today[neediest, default: 0]))
            } else if company >= 0.5 { reason = .usualToday }
            else { reason = .fitsToday }
            return Suggestion(exercise: exercise, reason: reason, score: score)
        }

        // Five ways to go on, not five versions of one.
        var picked: [Suggestion] = [], usedPatterns = Set<String>(), usedMuscles: [String: Int] = [:]
        for suggestion in scored.sorted(by: { ($1.score, $0.id) < ($0.score, $1.id) }) {
            guard picked.count < limit, let profile = profiles[suggestion.id] ?? profiles[history.canonical(suggestion.id)] else { continue }
            let primary = profile.roles.filter { $0.value >= 1 }.keys
            // Priority muscles may take more of the five places.
            let isTarget = primary.contains(where: targets.contains)
            if !profile.pattern.isEmpty, usedPatterns.contains(profile.pattern), !isTarget { continue }
            if primary.contains(where: { usedMuscles[$0, default: 0] >= (targets.contains($0) ? 3 : 2) }) { continue }
            usedPatterns.insert(profile.pattern)
            primary.forEach { usedMuscles[$0, default: 0] += 1 }
            picked.append(suggestion)
        }
        return picked
    }

    private static let opposites: [String: Set<String>] = [
        "push": ["row", "pull"], "press": ["pull", "row"], "chest": ["row"], "row": ["push", "press"], "pull": ["press", "push"],
        "biceps": ["triceps"], "triceps": ["biceps"], "knee": ["hamstrings", "hinge"], "quads": ["hamstrings"], "hamstrings": ["quads", "knee"]
    ]

    /// 1 for small exercises to 3 for heavy lifts. Exercises without a rating are judged by how many muscles they use.
    private static func demand(_ profile: ExerciseProfile) -> Int {
        profile.pattern.isEmpty && profile.roles.count >= 3 ? 2 : profile.demand
    }

    private static func fit(demand: Int, _ stage: Stage) -> Double {
        switch stage {
        case .start: demand >= 3 ? 1 : demand == 2 ? 0.8 : 0
        case .middle: demand >= 3 ? 0.3 : demand == 2 ? 1 : 0.6
        case .end: demand >= 3 ? -1.2 : demand == 2 ? 0 : 1
        }
    }

    /// The equipment answer of the training preferences. Anything but the two short lists means a gym.
    private static func isAvailable(_ profile: ExerciseProfile, with equipment: String) -> Bool {
        switch TrainingPreferences.Equipment(rawValue: equipment) {
        case .bodyweight: profile.bodyweight
        case .dumbbells, .dumbbellsAndBench: profile.bodyweight || profile.dumbbell
        case .gym, nil: true
        }
    }

    /// Working sets per muscle, an assisting muscle counting for its share.
    private func credits(_ workouts: [WorkoutSession]) -> [String: Double] {
        add(workouts.flatMap(\.exercises).map { ($0, $0.sets.filter(\.isWorkingSet).count) })
    }

    /// Today also counts the sets that are still to come.
    private func plannedCredits(_ session: WorkoutSession) -> [String: Double] {
        add(session.exercises.map { ($0, $0.sets.filter { !$0.isDrop && !$0.isWarmup }.count) })
    }

    private func add(_ exercises: [(WorkoutExercise, Int)]) -> [String: Double] {
        var result: [String: Double] = [:]
        for (exercise, sets) in exercises where sets > 0 {
            let roles = (profiles[exercise.definition.id] ?? profiles[history.canonical(exercise.definition.id)])?.roles ?? [:]
            for (muscle, share) in roles { result[muscle, default: 0] += share * Double(sets) }
        }
        return result
    }
}
