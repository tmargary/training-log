import Foundation

/// What a workout is for: strength for some muscles or the whole body, or stretching them.
public struct WorkoutFocus: Equatable, Sendable {
    /// Nothing but these groups. Empty means the whole body.
    public var groups: [TrainingPreferences.Priority]
    public var isStretching: Bool

    public init(groups: [TrainingPreferences.Priority] = [], isStretching: Bool = false) { self.groups = groups; self.isStretching = isStretching }
}

/// A planned workout whose exercises follow from its focus and its time.
public protocol FocusedWorkout {
    var groups: [TrainingPreferences.Priority] { get set }
    var minutes: Int { get set }
    /// Nil in plans for strength, also in those stored before stretching could be planned.
    var stretching: Bool? { get set }
}

public extension FocusedWorkout {
    var isStretching: Bool { stretching == true }

    var focus: WorkoutFocus { WorkoutFocus(groups: groups, isStretching: isStretching) }

    /// Stretching takes less time than a workout, so a change between the two brings the usual length of the other.
    mutating func setFocus(_ focus: WorkoutFocus, usualMinutes: Int) {
        if focus.isStretching != isStretching { minutes = focus.isStretching ? Stretching.usualMinutes : usualMinutes }
        groups = focus.groups
        stretching = focus.isStretching ? true : nil
    }
}

/// Plans sessions of held stretches. They train nothing: they do not count for a muscle's weekly sets or as a workout of the week.
public enum Stretching {
    struct Stretch: Decodable {
        let id: String
        /// The most stretched one first.
        let muscles: [String]
        let bothSides: Bool
    }
    private struct Resource: Decodable { let planned: [Stretch]; let others: [String] }

    private static let resource: Resource = {
        guard let url = Bundle.module.url(forResource: "Stretches", withExtension: "json"), let bytes = try? Data(contentsOf: url),
              let resource = try? JSONDecoder().decode(Resource.self, from: bytes) else { return Resource(planned: [], others: []) }
        return resource
    }()
    /// The holds that sessions are planned from, in the order to do them: standing first, then on the floor.
    static var all: [Stretch] { resource.planned }
    private static let byID = Dictionary(uniqueKeysWithValues: resource.planned.map { ($0.id, $0) })
    private static let ids = Set(resource.planned.map(\.id) + resource.others)

    public static let usualMinutes = 15
    public static let minuteChoices = [10, 15, 20, 30]
    public static var plannedIDs: [String] { all.map(\.id) }
    /// Seconds of a hold, for each side where a stretch has two.
    static let hold = 30.0
    static let rest = 10
    /// Getting into the next stretch.
    private static let transition = 15.0
    private static let usualSets = 2, mostSets = 4

    public static func isStretch(_ id: String) -> Bool { ids.contains(id) }
    public static func isStretching(_ exercises: [String]) -> Bool { !exercises.isEmpty && exercises.allSatisfy(isStretch) }
    /// Whether the hold is done once on each side. Nil for anything that sessions are not planned from.
    public static func hasTwoSides(_ id: String) -> Bool? { byID[id]?.bothSides }
    /// Shares like those of trained muscles, for showing what a session stretches.
    public static func muscles(of id: String) -> [String: Double] {
        Dictionary(uniqueKeysWithValues: (byID[id]?.muscles ?? []).enumerated().map { ($0.element, $0.offset == 0 ? 1 : 0.5) })
    }

    static func seconds(_ items: [PlannedExercise]) -> Double {
        items.reduce(0) { $0 + seconds($1.id, sets: $1.sets, hold: $1.high, rest: $1.rest) }
    }

    private static func seconds(_ id: String, sets: Int, hold: Double = hold, rest: Int = rest) -> Double {
        Double(sets) * (hold * (byID[id]?.bothSides == true ? 2 : 1) + Double(rest)) + transition
    }

    static func item(_ id: String, sets: Int = usualSets, low: Double = hold, high: Double = hold, rest: Int = rest) -> PlannedExercise {
        PlannedExercise(id: id, sets: sets, low: low, high: high, rir: nil, rest: rest, load: nil, amount: low, amounts: Array(repeating: low, count: sets), reason: "stretching", style: nil)
    }

    // MARK: Choosing

    /// Stretches for the chosen muscles, or for the whole body: first one for each muscle, then more for those with the fewest.
    static func plan(data: TrainingData, checkIn: WorkoutCheckIn) -> WorkoutPlan {
        let excluded = Set(data.trainingPreferences.excluded.map(key)), sore = Set(checkIn.sore)
        let targets = checkIn.targets.map(Set.init)
        let usable = all.filter { stretch in
            guard let main = stretch.muscles.first, !sore.contains(main), !excluded.contains(key(stretch.id)) else { return false }
            return targets.map { $0.contains(main) } ?? true
        }
        let wanted = targets ?? Set(usable.flatMap(\.muscles))
        let budget = Double(checkIn.minutes * 60)
        var chosen: [Stretch] = [], held: [String: Int] = [:], used = 0.0
        /// Muscles that nothing holds yet count most, then those with few holds. The list decides between equals.
        func worth(_ stretch: Stretch) -> Double {
            stretch.muscles.filter(wanted.contains).reduce(0) { $0 + 1 / pow(4, Double(held[$1, default: 0])) }
        }
        var left = usable
        while let next = left.enumerated().max(by: { (worth($0.element), -$0.offset) < (worth($1.element), -$1.offset) }) {
            left.remove(at: next.offset)
            guard used + seconds(next.element.id, sets: usualSets) <= budget else { continue }
            chosen.append(next.element)
            used += seconds(next.element.id, sets: usualSets)
            for muscle in next.element.muscles { held[muscle, default: 0] += 1 }
        }
        var items = ordered(chosen.map(\.id)).map { item($0) }
        // Exchanges made by the user, as long as the stretch is not there twice.
        var originals: [String: String] = [:]
        for index in items.indices {
            let original = items[index].id
            if let other = checkIn.swaps[original], byID[other] != nil, !items.contains(where: { $0.id == other }) { items[index] = item(other) }
            originals[items[index].id] = original
        }
        let planned = Set(items.map(\.id))
        let alternatives = Dictionary(uniqueKeysWithValues: items.map { item in
            (item.id, usable.filter { !planned.contains($0.id) && !Set($0.muscles).isDisjoint(with: byID[item.id]?.muscles ?? []) }.map(\.id))
        })
        let candidates = checkIn.pool == true ? usable.map {
            WorkoutPlan.Candidate(exercise: item($0.id), roles: muscles(of: $0.id), compound: false, movement: "stretch", difficulty: 1, seconds: seconds($0.id, sets: usualSets))
        } : nil
        return plan(filling(items, budget: budget), alternatives: alternatives, originals: originals, candidates: candidates)
    }

    /// A language model's numbers as a session within the time. Stretches it left time for are added.
    static func assemble(picks: [Int], from plan: WorkoutPlan, minutes: Int) -> WorkoutPlan {
        let candidates = plan.candidates ?? [], budget = Double(minutes * 60)
        var chosen: [String] = [], used = 0.0
        for id in picks.filter({ candidates.indices.contains($0 - 1) }).map({ candidates[$0 - 1].exercise.id }) + plan.items.map(\.id)
        where !chosen.contains(id) && used + seconds(id, sets: usualSets) <= budget {
            chosen.append(id)
            used += seconds(id, sets: usualSets)
        }
        return Self.plan(filling(ordered(chosen).map { item($0) }, budget: budget), alternatives: nil, originals: nil, candidates: nil)
    }

    private static func ordered(_ ids: [String]) -> [String] { plannedIDs.filter(Set(ids).contains) }

    /// Holds each stretch more often while there is time, one round after another.
    private static func filling(_ items: [PlannedExercise], budget: Double) -> [PlannedExercise] {
        var items = items
        for sets in usualSets..<mostSets {
            for index in items.indices {
                var more = items
                more[index] = item(items[index].id, sets: sets + 1)
                if seconds(more) <= budget { items = more }
            }
        }
        return items
    }

    private static func plan(_ items: [PlannedExercise], alternatives: [String: [String]]?, originals: [String: String]?, candidates: [WorkoutPlan.Candidate]?) -> WorkoutPlan {
        var plan = WorkoutPlan(items: items, minutes: Int((seconds(items) / 60).rounded(.up)), credits: [:], gaps: [:], unmapped: [], deferred: [], unknownEffort: false,
                               alternatives: alternatives, originals: originals, offersDumbbells: nil, gainsWeightFast: nil)
        plan.candidates = candidates
        return plan
    }

    /// Excluded exercises are stored by name, which the identifiers follow.
    private static func key(_ name: String) -> String {
        name.lowercased().replacingOccurrences(of: "repdb-", with: "").filter { $0.isLetter || $0.isNumber }
    }

    // MARK: With a language model

    static let instructions = """
    You are a mobility coach who builds one stretching session from a numbered list of held stretches.
    Fill the available time without going over it. Answer with numbers from the list, in the order to do them.
    Cover every muscle that is asked for, the ones trained in the last two days first. Do not choose strength exercises.
    """

    static func prompt(plan: WorkoutPlan, data: TrainingData, checkIn: WorkoutCheckIn, isRoutine: Bool, name: (String) -> String, now: Date) -> String {
        var lines = ["Stretching session. Time: \(checkIn.minutes) minutes.",
                     checkIn.targets.map { "Stretch only: \($0.joined(separator: ", "))." } ?? "Stretch the whole body."]
        if !checkIn.sore.isEmpty { lines.append("Sore, avoid: \(checkIn.sore.joined(separator: ", ")).") }
        if isRoutine { lines.append("This is a routine to repeat for weeks: keep it balanced.") }
        else {
            let recent = data.workouts.filter { $0.status == .completed && !$0.isStretching && (0..<2 * 86_400).contains(now.timeIntervalSince($0.startedAt)) }
            let names = recent.flatMap(\.trainedExercises).map { name($0.definition.id) }
            if !names.isEmpty { lines.append("Trained in the last two days: \(names.prefix(16).joined(separator: ", ")).") }
        }
        lines.append("Stretches (number. name, muscles, minutes):")
        for (index, candidate) in (plan.candidates ?? []).enumerated() {
            let muscles = byID[candidate.exercise.id]?.muscles.joined(separator: "/") ?? ""
            lines.append("\(index + 1). \(name(candidate.exercise.id)), \(muscles), \(String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), candidate.seconds / 60))")
        }
        return lines.joined(separator: "\n")
    }
}

public extension WorkoutPlan {
    var isStretching: Bool { Stretching.isStretching(items.map(\.id)) }
}

public extension WorkoutSession {
    /// Nothing but stretches was done.
    var isStretching: Bool { Stretching.isStretching(trainedExercises.map(\.definition.id)) }
}
