import Foundation

/// Presentation-independent metrics and suggested input values for the active logger.
public struct WorkoutLogging: Sendable {
    public struct Entry: Equatable, Sendable {
        public let weight: Double?
        public let amount: Double?
        /// What a cardio machine was set to for the set before, today or last time.
        public let level: Double?

        public init(weight: Double?, amount: Double?, level: Double? = nil) {
            self.weight = weight
            self.amount = amount
            self.level = level
        }
    }

    public struct Position: Equatable, Sendable {
        public let exerciseID: UUID
        public let setID: UUID
        let block: Int
        let round: Int
        let drop: Bool
    }

    public init() {}

    public func volume(_ session: WorkoutSession) -> Double {
        session.exercises.filter(\.isRepetitionBased).flatMap(\.sets).map(\.volume).reduce(0, +)
    }

    /// Earlier sessions of an exercise, newest first.
    public func earlierSessions(of exercise: WorkoutExercise, in session: WorkoutSession, history: [WorkoutSession], aliases: [String: String] = [:]) -> [ExerciseHistory.Session] {
        let earlier = history.filter { $0.id != session.id && $0.startedAt <= session.startedAt }
        return ExerciseHistory(aliases: aliases).sessions(of: exercise.definition, in: earlier)
    }

    /// The style a set most likely has: the pattern of the last session while today follows it, otherwise the style of the set before.
    public func style(for exercise: WorkoutExercise, index: Int, previous: [WorkoutSet]) -> SetStyle {
        guard exercise.sets.indices.contains(index) else { return .standard }
        let set = exercise.sets[index], logged = exercise.sets[..<index].filter(\.isWorkingSet)
        if set.isLogged { return set.style }
        if set.isDrop, let last = logged.last { return last.style }
        let position = exercise.sets[..<index].filter { !$0.isDrop && !$0.isWarmup }.count
        let follows = zip(logged, previous).allSatisfy { $0.style == $1.style }
        if follows, !previous.isEmpty { return previous[min(position, previous.count - 1)].style }
        return logged.last?.style ?? exercise.prescription?.style ?? .standard
    }

    /// Values to begin with. `previous` holds the sets of the same style from the last session that had any,
    /// and `typed` the weights entered today for sets of this style that are not logged yet.
    public func entry(for exercise: WorkoutExercise, index: Int, previous: [WorkoutSet], typed: [UUID: Double] = [:], style: SetStyle = .standard, bodyweight: Bool = false, increment: Double = 2.5) -> Entry {
        guard exercise.sets.indices.contains(index) else { return Entry(weight: nil, amount: nil) }
        let set = exercise.sets[index]
        let logged = exercise.sets[..<index].filter(\.isWorkingSet)
        let preceding = logged.last { $0.style == style } ?? (previous.isEmpty ? logged.last { $0.style.isComparable(to: style) } : nil)
        // The nearest set before this one decides, so a typed weight counts only when no later set is logged.
        let nearest = set.isLogged ? nil : exercise.sets[..<index].last { !$0.isDrop && !$0.isWarmup && ($0.isLogged ? $0.style == style : typed[$0.id] != nil) }
        let typedWeight = nearest.flatMap { $0.isLogged ? nil : typed[$0.id] }
        // Waiting sets before this one count as the same style unless a logged one says otherwise.
        let regularIndex = exercise.sets[..<index].filter { !$0.isDrop && !$0.isWarmup && (!$0.isLogged || $0.style == style) }.count
        let historical = previous.isEmpty ? nil : previous[min(regularIndex, previous.count - 1)]
        let prescription = exercise.prescription.flatMap { plan in
            let planned = plan.style ?? .standard
            return planned == style || (previous.isEmpty && planned.isComparable(to: style)) ? plan : nil
        }
        let plannedAmount = prescription?.amounts.flatMap { $0.indices.contains(regularIndex) ? $0[regularIndex] : nil } ?? prescription?.amount
        // The weight lifted today counts more than the plan: whoever loaded another one keeps it for the next set.
        var weight = typedWeight ?? preceding?.weightKg ?? prescription?.load ?? historical?.weightKg ?? (bodyweight ? 0 : nil)
        var amount = plannedAmount ?? preceding?.amount ?? historical?.amount
        if set.isDrop {
            weight = (typedWeight ?? preceding?.weightKg ?? weight).map { value in
                let step = increment.isFinite && increment > 0 ? increment : 1
                return max(0, (value * 0.75 / step).rounded() * step)
            }
            amount = max(6, (prescription?.low ?? preceding?.amount ?? amount ?? 8) - 2)
        }
        return Entry(weight: exercise.definition.unit.needsWeight ? (typedWeight == nil ? set.weightKg : nil) ?? weight : nil, amount: set.amount ?? amount,
                     level: set.level ?? preceding?.level ?? historical?.level)
    }

    /// Groups are consecutive exercises; each round visits each member, followed by its final drop sets.
    public func positions(in session: WorkoutSession) -> [Position] {
        var blocks: [[WorkoutExercise]] = []
        for exercise in session.exercises {
            if let group = exercise.groupID, blocks.last?.last?.groupID == group {
                blocks[blocks.count - 1].append(exercise)
            } else { blocks.append([exercise]) }
        }
        return blocks.enumerated().flatMap { block, members in
            let rounds = members.map { exercise -> [[WorkoutSet]] in
                var rounds = exercise.sets.filter { !$0.isDrop }.map { [$0] }
                let drops = exercise.sets.filter(\.isDrop)
                if rounds.isEmpty { rounds = [drops] }
                else { rounds[rounds.count - 1].append(contentsOf: drops) }
                return rounds
            }
            return (0..<(rounds.map(\.count).max() ?? 0)).flatMap { round in
                members.indices.flatMap { member -> [Position] in
                    guard rounds[member].indices.contains(round) else { return [] }
                    return rounds[member][round].map { Position(exerciseID: members[member].id, setID: $0.id, block: block, round: round, drop: $0.isDrop) }
                }
            }
        }
    }

    public func next(in session: WorkoutSession, after setID: UUID? = nil) -> Position? {
        let all = positions(in: session)
        let pending = Set(session.exercises.flatMap(\.sets).filter { !$0.isLogged }.map(\.id))
        let latest = setID ?? session.exercises.flatMap(\.sets).filter(\.isLogged).max { ($0.loggedAt ?? .distantPast) < ($1.loggedAt ?? .distantPast) }?.id
        guard let latest, let index = all.firstIndex(where: { $0.setID == latest }) else { return all.first { pending.contains($0.setID) } }
        return all.dropFirst(index + 1).first { pending.contains($0.setID) } ?? all.prefix(index).first { pending.contains($0.setID) }
    }

    public func rest(after setID: UUID, in session: WorkoutSession) -> Int? {
        let all = positions(in: session)
        guard let current = all.first(where: { $0.setID == setID }), let next = next(in: session, after: setID),
              let exercise = session.exercises.first(where: { $0.id == current.exerciseID }) else { return nil }
        if next.exerciseID == current.exerciseID && next.drop { return nil }
        let isGrouped = all.contains { $0.block == current.block && $0.exerciseID != current.exerciseID }
        if isGrouped && current.block == next.block && current.round == next.round { return 20 }
        return restLength(of: exercise)
    }

    /// The rest after a set, or after a round of a superset: the chosen time, then the prescribed one.
    public func restLength(of exercise: WorkoutExercise) -> Int {
        exercise.restSeconds ?? (exercise.groupID != nil ? 90 : max(1, min(600, exercise.prescription?.rest ?? 90)))
    }

    /// The sets of a superset round that still wait, beginning with the given one. Drop sets are logged on their own.
    public func openRound(from setID: UUID, in session: WorkoutSession) -> [Position] {
        let all = positions(in: session)
        guard let start = all.firstIndex(where: { $0.setID == setID }), !all[start].drop else { return [] }
        let pending = Set(session.exercises.flatMap(\.sets).filter { !$0.isLogged }.map(\.id))
        return all[start...].filter { $0.block == all[start].block && $0.round == all[start].round && !$0.drop && pending.contains($0.setID) }
    }

    /// Estimated one-repetition maximum by the web app's rule: two repetitions in reserve when unknown, and no estimate above 15.
    public func estimatedMaximum(_ sets: [WorkoutSet]) -> Double? {
        sets.compactMap { set in
            guard set.isLogged, !set.isDrop, !set.isWarmup, let weight = set.weightKg, weight > 0, let amount = set.amount else { return nil }
            let total = amount + Double(set.rir ?? 2)
            return total > 15 ? nil : weight * (1 + total / 30)
        }.max()
    }

    /// The new estimated maximum when these sets beat every earlier session in the same style.
    public func record(of exercise: WorkoutExercise, earlier: [ExerciseHistory.Session]) -> LiveRecord? {
        guard exercise.isRepetitionBased else { return nil }
        return SetStyle.allCases.compactMap { style -> LiveRecord? in
            let sets = exercise.sets.filter { $0.style == style }
            guard let now = estimatedMaximum(sets), let set = sets.first(where: { estimatedMaximum([$0]) == now }),
                  let best = ExerciseHistory.sessions(earlier, of: style).compactMap({ estimatedMaximum($0.sets) }).max(), now > best + 0.05 else { return nil }
            return LiveRecord(setID: set.id, now: now, previous: best)
        }.max { $0.now < $1.now }
    }
}

/// An estimated maximum of the running workout that beats every earlier one.
public struct LiveRecord: Equatable, Sendable {
    /// The first set that reached it.
    public let setID: UUID
    public let now: Double
    public let previous: Double
}
