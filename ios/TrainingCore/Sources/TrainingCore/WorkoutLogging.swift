import Foundation

/// Presentation-independent metrics and suggested input values for the active logger.
public struct WorkoutLogging: Sendable {
    public struct Entry: Equatable, Sendable {
        public let weight: Double?
        public let amount: Double?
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
        session.exercises.filter { [.reps, .side].contains($0.definition.unit) }.reduce(0) { total, exercise in
            total + exercise.sets.filter { $0.isLogged && !$0.isWarmup }.reduce(0) { $0 + ($1.weightKg ?? 0) * ($1.amount ?? 0) }
        }
    }

    public func previousSets(for exercise: WorkoutExercise, in session: WorkoutSession, history: [WorkoutSession], aliases: [String: String] = [:]) -> [WorkoutSet] {
        func canonical(_ id: String) -> String {
            if id.hasPrefix("custom-") { return id }
            let key = id.lowercased().replacingOccurrences(of: "_", with: " ").replacingOccurrences(of: "-", with: " ")
            return aliases[id] ?? aliases[key] ?? id
        }
        let matching = history.filter { $0.status == .completed && $0.id != session.id && $0.startedAt <= session.startedAt }
            .sorted { $0.startedAt > $1.startedAt }
        for workout in matching {
            let sets = workout.exercises.filter {
                canonical($0.definition.id) == canonical(exercise.definition.id) && $0.definition.unit == exercise.definition.unit
            }.flatMap(\.sets).filter { $0.isLogged && !$0.isDrop && !$0.isWarmup }
            if !sets.isEmpty { return sets }
        }
        return []
    }

    public func entry(for exercise: WorkoutExercise, index: Int, previous: [WorkoutSet], bodyweight: Bool = false, increment: Double = 2.5) -> Entry {
        guard exercise.sets.indices.contains(index) else { return Entry(weight: nil, amount: nil) }
        let set = exercise.sets[index]
        let preceding = exercise.sets[..<index].last { $0.isLogged && !$0.isDrop && !$0.isWarmup }
        let regularIndex = exercise.sets[..<index].filter { !$0.isDrop && !$0.isWarmup }.count
        let historical = previous.isEmpty ? nil : previous[min(regularIndex, previous.count - 1)]
        let prescription = exercise.prescription
        let plannedAmount = prescription?.amounts.flatMap { $0.indices.contains(regularIndex) ? $0[regularIndex] : nil } ?? prescription?.amount
        var weight = prescription?.load ?? preceding?.weightKg ?? historical?.weightKg ?? (bodyweight ? 0 : nil)
        var amount = plannedAmount ?? preceding?.amount ?? historical?.amount
        if set.isDrop {
            weight = (preceding?.weightKg ?? weight).map { value in
                let step = increment.isFinite && increment > 0 ? increment : 1
                return max(0, (value * 0.75 / step).rounded() * step)
            }
            amount = max(6, (prescription?.low ?? preceding?.amount ?? amount ?? 8) - 2)
        }
        return Entry(weight: exercise.definition.unit.needsWeight ? set.weightKg ?? weight : nil, amount: set.amount ?? amount)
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
        return isGrouped ? 90 : max(1, min(600, exercise.prescription?.rest ?? 90))
    }
}
