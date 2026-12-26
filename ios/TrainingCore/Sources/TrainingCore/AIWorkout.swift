import Foundation

/// What a language model is told when it builds a session, and how its choice becomes a plan.
public enum AIWorkout {
    /// The short form of TRAINING_RESEARCH.md. The user can rewrite it.
    public static let defaultRules = """
    A muscle grows with about 10 or more hard sets a week, with less gained from each further set; in one session, stop at about 11 sets for a muscle. Train each muscle on two days or more. Favour muscles short of their weekly sets and spare those trained hard in the last two days.

    Do the muscles that matter most first, multi-joint exercises before single-joint ones, and do not repeat one movement more than twice. End sets 1 to 3 repetitions short of failure. Use heavy loads for strength; for size a wide range works. Rest at least a minute, longer after heavy lifts.
    """
    public static let rulesLimit = 1200

    /// What the model is told before the request: its task, then the rules.
    public static func instructions(rules: String) -> String {
        """
        You are a strength coach who builds one gym session from a numbered exercise list.
        Fill the available time without going over it. Answer with exercise numbers from the list, in the order to do them.
        Follow these rules:
        \(rules.prefix(rulesLimit))
        """
    }

    /// The exercises on offer, numbered from 1 in the order of `plan.candidates`.
    public static let offered = 30

    public static func prompt(plan: WorkoutPlan, data: TrainingData, checkIn: WorkoutCheckIn, name: (String) -> String, now: Date = Date()) -> String {
        let goal = data.trainingPreferences.goal == .strength ? "strength" : "muscle growth"
        let effort = ["low": "easy", "high": "hard"][checkIn.energy] ?? "normal"
        var lines = ["Goal: \(goal). Time: \(checkIn.minutes) minutes. Effort: \(effort)."]
        if let targets = checkIn.targets, !targets.isEmpty { lines.append("Train only: \(targets.joined(separator: ", ")).") }
        else {
            let priorities = data.trainingPreferences.priorities.flatMap(\.muscles).sorted()
            lines.append("Full body." + (priorities.isEmpty ? "" : " Priority: \(priorities.joined(separator: ", "))."))
        }
        if !checkIn.sore.isEmpty { lines.append("Sore, avoid: \(checkIn.sore.joined(separator: ", ")).") }

        let week = data.workouts.filter { $0.status == .completed && now.timeIntervalSince($0.startedAt) < 7 * 86_400 }
            .sorted { $0.startedAt > $1.startedAt }.prefix(7)
        lines.append("Last 7 days:")
        if week.isEmpty { lines.append("no workouts") }
        for workout in week {
            let done = workout.exercises.compactMap { exercise -> String? in
                let sets = exercise.sets.filter(\.isWorkingSet).count
                return sets > 0 ? "\(name(exercise.definition.id)) x\(sets)" : nil
            }
            let ago = max(0, Int(now.timeIntervalSince(workout.startedAt) / 86_400))
            lines.append("\(ago) days ago: " + done.prefix(8).joined(separator: ", "))
        }

        lines.append("Exercises (number. name, main muscles, kind, minutes):")
        for (index, candidate) in (plan.candidates ?? []).prefix(offered).enumerated() {
            let muscles = candidate.roles.filter { $0.value >= 1 }.keys.sorted().joined(separator: "/")
            lines.append("\(index + 1). \(name(candidate.exercise.id)), \(muscles), \(candidate.compound ? "multi-joint" : "single-joint"), \(Int((candidate.seconds / 60).rounded()))")
        }
        return lines.joined(separator: "\n")
    }

    private static let warmup = 480.0, transition = 75.0, mostSets = 11.0

    /// The model's numbers as a plan. Whatever it answers, the plan keeps to the time and to the session limit of a
    /// muscle, puts multi-joint exercises first, and takes the algorithm's exercises for time the model left open.
    public static func assemble(picks: [Int], from plan: WorkoutPlan, minutes: Int) -> WorkoutPlan {
        let candidates = Array((plan.candidates ?? []).prefix(offered))
        var chosen: [WorkoutPlan.Candidate] = [], sets: [String: Double] = [:], seconds = warmup - transition
        func take(_ candidate: WorkoutPlan.Candidate) {
            let count = Double(candidate.exercise.sets), added = candidate.seconds + transition
            guard !chosen.contains(where: { $0.exercise.id == candidate.exercise.id }), seconds + added <= Double(minutes * 60),
                  !candidate.roles.contains(where: { $0.value >= 1 && sets[$0.key, default: 0] + count > mostSets }) else { return }
            chosen.append(candidate)
            seconds += added
            for (muscle, share) in candidate.roles { sets[muscle, default: 0] += share * count }
        }
        for pick in picks where candidates.indices.contains(pick - 1) { take(candidates[pick - 1]) }
        guard !chosen.isEmpty else { return plan }
        let algorithm = plan.items.compactMap { item in candidates.first { $0.exercise.id == item.id } }
        for candidate in algorithm + candidates { take(candidate) }
        let ordered = chosen.filter(\.compound) + chosen.filter { !$0.compound }
        return plan.replacing(items: ordered.map(\.exercise), minutes: Int((seconds / 60).rounded(.up)))
    }
}

public extension TrainingData {
    /// The rules the AI creator follows. An empty or unchanged text is not stored, so a better default reaches everyone.
    var coachingRules: String {
        get { records("settings")["aiRules"]?.string ?? AIWorkout.defaultRules }
        set {
            let text = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            setRecord(text.isEmpty || text == AIWorkout.defaultRules ? nil : .string(text), id: "aiRules", collection: "settings")
        }
    }
}
