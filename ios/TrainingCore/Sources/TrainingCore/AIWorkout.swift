import Foundation

/// What a language model is told when it builds a session, and how its choice becomes a plan.
public enum AIWorkout {
    /// The short form of TRAINING_RESEARCH.md. The user can rewrite it.
    public static let defaultRules = """
    A muscle grows with about 10 or more hard sets a week, with less gained from each further set; in one session, stop at about 11 sets for a muscle. Train each muscle on two days or more. Favour muscles short of their weekly sets and spare those trained hard in the last two days. Full-body and split sessions work equally well at the same weekly sets.

    Do the muscles that matter most first, multi-joint exercises before single-joint ones, and do not repeat one movement more than twice. End sets 1 to 3 repetitions short of failure. Use heavy loads for strength; for size a wide range works. Rest at least a minute, longer after heavy lifts. Several short nights in a row lower strength in multi-joint lifts: then keep the weight and do not push for records.
    """
    public static let rulesLimit = 1200

    /// What the model is told before the request: its task, then the rules.
    /// The rules are about training, so stretching has its own.
    public static func instructions(rules: String, isStretching: Bool = false) -> String {
        if isStretching { return Stretching.instructions }
        return """
        You are a strength coach who builds one gym session from a numbered exercise list.
        Fill the available time without going over it. Answer with exercise numbers from the list, in the order to do them.
        Past sets read as weight x reps @ reps left in reserve. 0 or 1 left means near failure: give that muscle time to recover. 3 or more left means it has more to give.
        Follow these rules:
        \(rules.prefix(rulesLimit))
        """
    }

    /// What a hard day asks of an AI, in the words the app's own plan follows.
    static let hardDay = "Hard day: end working sets with 1–2 reps left in reserve, choose heavy multi-joint lifts over easier exercises, and give them one more set than usual, within the time."

    static func goal(of data: TrainingData) -> String {
        switch data.trainingPreferences.goal {
        case .strength: "strength"
        case .muscle: "muscle growth"
        case .gain: "gain body weight and muscle, starting out lean"
        }
    }

    /// What the goal of gaining weight means for a session, and how it is going. Empty with another goal.
    static func gaining(_ data: TrainingData, now: Date) -> [String] {
        guard data.trainingPreferences.goal == .gain else { return [] }
        var lines = ["Build the session on multi-joint lifts that can take more weight or reps from week to week. Food drives this goal, so do not add sets or conditioning beyond the time to make up for slow gain."]
        if let gain = WeightGain(data: data, now: now), let weekly = gain.weekly {
            let pace = gain.pace == .slow ? "below" : gain.pace == .fast ? "above" : "within"
            lines.append("Body weight changes by \(String(format: "%+.2f", weekly)) kg a week, \(pace) the target of \(String(format: "%.2f–%.2f", gain.target.lowerBound, gain.target.upperBound)) kg.")
        }
        return lines
    }

    /// The muscles of the workouts planned for the next two days, which today should leave fresh.
    /// A whole-body day is left out: it would ask to spare everything.
    static func plannedNext(_ data: TrainingData, now: Date) -> String? {
        let today = MetricService.day(now), last = MetricService.day(now.addingTimeInterval(2 * 86_400))
        let days = data.plannedDays.filter { $0.day > today && $0.day <= last && !$0.groups.isEmpty && !$0.isStretching }.map { planned in
            "\(planned.day): " + planned.groups.flatMap(\.muscles).joined(separator: ", ")
        }
        return days.isEmpty ? nil : days.joined(separator: "; ") + ". Today is \(today). Leave the muscles of those days fresh."
    }

    /// The working and drop sets of an exercise, as `60x8@2`: kilograms, repetitions or seconds, reps left in reserve. Cardio reads as `1200 level 8`.
    static func history(of exercise: WorkoutExercise) -> String {
        exercise.sets.filter { $0.isLogged && !$0.isWarmup }.map { set in
            let amount = set.amount.map(number) ?? "?"
            var text = (set.weightKg.map { "\(number($0))x\(amount)" } ?? amount) + (set.rir.map { "@\($0)" } ?? "")
            if set.isDrop { text += " drop" }
            if let level = set.level { text += " " + (Cardio.level(of: exercise.definition.id) ?? .level).text(number(level), .en) }
            if set.style != .standard { text += " \(set.style.rawValue)" }
            return text
        }.joined(separator: ", ")
    }

    static func number(_ value: Double) -> String { value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value) }

    /// Each exercise's latest finished sets, and how many days ago they were done.
    static func latest(in data: TrainingData, since days: Int, now: Date) -> [String: (ago: Int, exercise: WorkoutExercise)] {
        var latest: [String: (ago: Int, exercise: WorkoutExercise)] = [:]
        let workouts = data.workouts.filter { $0.status == .completed && now.timeIntervalSince($0.startedAt) < Double(days) * 86_400 }
        for workout in workouts.sorted(by: { $0.startedAt > $1.startedAt }) {
            let ago = max(0, Int(now.timeIntervalSince(workout.startedAt) / 86_400))
            for exercise in workout.exercises where latest[exercise.definition.id] == nil && !history(of: exercise).isEmpty {
                latest[exercise.definition.id] = (ago, exercise)
            }
        }
        return latest
    }

    /// The exercises on offer, numbered from 1 in the order of `plan.candidates`.
    public static let offered = 30

    /// `planned` are workouts in the data that are only expected by then: they are told by their number of sets.
    public static func prompt(plan: WorkoutPlan, data: TrainingData, checkIn: WorkoutCheckIn, planned: Set<UUID> = [], isRoutine: Bool = false, name: (String) -> String, now: Date = Date()) -> String {
        if checkIn.stretching == true { return Stretching.prompt(plan: plan, data: data, checkIn: checkIn, isRoutine: isRoutine, name: name, now: now) }
        let effort = ["low": "easy", "high": "hard"][checkIn.energy] ?? "normal"
        var lines = ["Goal: \(goal(of: data)). Time: \(checkIn.minutes) minutes. Effort: \(effort)."]
        if checkIn.energy == "high" { lines.append(hardDay) }
        lines += gaining(data, now: now)
        if let planned = plannedNext(data, now: now) { lines.append("Planned next: \(planned)") }
        if let weight = data.series(.weights, field: "kg").last { lines.append("Body weight: \(number(weight.value)) kg.") }
        // Only last night says something about today.
        if let night = data.series(.sleep, field: "hours").last, night.day == MetricService.day(now) { lines.append("Slept \(number(night.value)) hours last night.") }
        if let targets = checkIn.targets, !targets.isEmpty { lines.append("Train only: \(targets.joined(separator: ", ")).") }
        else {
            let priorities = data.trainingPreferences.priorities.flatMap(\.muscles).sorted()
            lines.append("Full body." + (priorities.isEmpty ? "" : " Priority: \(priorities.joined(separator: ", "))."))
        }
        if !checkIn.sore.isEmpty { lines.append("Sore, avoid: \(checkIn.sore.joined(separator: ", ")).") }

        let week = data.workouts.filter { $0.status == .completed && !$0.isStretching && now.timeIntervalSince($0.startedAt) < 7 * 86_400 }
            .sorted { $0.startedAt > $1.startedAt }.prefix(7)
        if isRoutine { lines.append("This is a routine to repeat for weeks: choose lasting main lifts and a balance of movements.") }
        else {
            lines.append("Last 7 days:")
            if week.isEmpty { lines.append("no workouts") }
        }
        for workout in week {
            let done = workout.exercises.compactMap { exercise -> String? in
                let sets = planned.contains(workout.id) ? "\(exercise.sets.count) sets" : history(of: exercise)
                return sets.isEmpty ? nil : "\(name(exercise.definition.id)) \(sets)"
            }
            let ago = max(0, Int(now.timeIntervalSince(workout.startedAt) / 86_400))
            // The model's context is small: a week of long workouts is cut, newest first.
            lines.append("\(ago) days ago: " + done.prefix(8).joined(separator: "; "))
        }

        lines.append("Exercises (number. name, main muscles, kind, difficulty from 1 to 5, minutes, last time if over a week ago):")
        var done = data
        done.workouts.removeAll { planned.contains($0.id) }
        let before = latest(in: done, since: 90, now: now)
        for (index, candidate) in (plan.candidates ?? []).prefix(offered).enumerated() {
            let muscles = candidate.roles.filter { $0.value >= 1 }.keys.sorted().joined(separator: "/")
            var line = "\(index + 1). \(name(candidate.exercise.id)), \(muscles), \(candidate.compound ? "multi-joint" : "single-joint"), \(candidate.difficulty)/5, \(Int((candidate.seconds / 60).rounded()))"
            // The past week is listed in full above.
            if let last = before[candidate.exercise.id], last.ago >= 7 { line += ", \(last.ago) days ago \(history(of: last.exercise))" }
            lines.append(line)
        }
        return lines.joined(separator: "\n")
    }

    /// Equally hard exercises keep their order.
    private static func hardestFirst(_ exercises: [WorkoutPlan.Candidate]) -> [WorkoutPlan.Candidate] {
        exercises.enumerated().sorted { ($1.element.difficulty, $0.offset) < ($0.element.difficulty, $1.offset) }.map(\.element)
    }

    private static let warmup = 480.0, transition = 75.0, mostSets = 11.0

    /// The model's numbers as a plan. Whatever it answers, the plan keeps to the time and to the session limit of a
    /// muscle, puts multi-joint exercises first, the hardest before the others, and takes the algorithm's exercises for
    /// time the model left open. On a hard day the big lifts are placed before any single-joint exercise gets time, and
    /// the algorithm adds the movements the model left out.
    public static func assemble(picks: [Int], from plan: WorkoutPlan, minutes: Int, hard: Bool = false) -> WorkoutPlan {
        if plan.isStretching { return Stretching.assemble(picks: picks, from: plan, minutes: minutes) }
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
        let picked = picks.filter { candidates.indices.contains($0 - 1) }.map { candidates[$0 - 1] }
        guard !picked.isEmpty else { return plan }
        let algorithm = plan.items.compactMap { item in candidates.first { $0.exercise.id == item.id } }
        if hard {
            hardestFirst(picked.filter(\.compound)).forEach(take)
            for lift in algorithm where lift.compound && !chosen.contains(where: { $0.movement == lift.movement }) { take(lift) }
        }
        picked.forEach(take)
        guard !chosen.isEmpty else { return plan }
        for candidate in algorithm + candidates { take(candidate) }
        let ordered = hardestFirst(chosen.filter(\.compound)) + chosen.filter { !$0.compound }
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
