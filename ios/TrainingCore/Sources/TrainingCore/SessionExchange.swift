import Foundation

/// A workout planned outside the app: a briefing for another AI to plan from, and its answer read back.
public enum SessionExchange {
    public struct Exercise: Equatable, Sendable {
        public let name: String
        public let sets, reps: Int
        public let weightKg: Double?
        public let rir: Int?
        public let restSeconds: Int
    }

    public struct Session: Equatable, Sendable {
        public let title: String
        public let exercises: [Exercise]
    }

    private struct Reply: Decodable {
        struct Entry: Decodable {
            let name: String
            let sets: Int
            let reps: Int
            let weightKg: Double?
            let rir: Int?
            let restSeconds: Int?
        }
        let amoor: Int
        let title: String?
        let exercises: [Entry]
    }

    /// The form of an answer, as the briefing shows it.
    static let example = #"{"amoor":1,"title":"Chest day","exercises":[{"name":"Barbell Bench Press","sets":3,"reps":8,"weightKg":60,"rir":2,"restSeconds":120}]}"#

    /// Reads the session from an answer, which may have words around it: a code block, or a whole conversation,
    /// whose last session counts. Nil if there is none that can be used.
    public static func parse(_ text: String) -> Session? {
        guard text.utf8.count <= 200_000 else { return nil }
        // The example in the request is not a workout, so pasting the request back starts nothing.
        let text = text.replacingOccurrences(of: example, with: "")
        // Every "{" may open the session; the first one that reads as one wins.
        let closings = text.indices.filter { text[$0] == "}" }.reversed()
        for start in text.indices.reversed() where text[start] == "{" {
            guard text[start...].prefix(200).contains("\"amoor\"") else { continue }
            for end in closings where end > start {
                guard let reply = try? JSONDecoder().decode(Reply.self, from: Data(text[start...end].utf8)) else { continue }
                return session(reply)
            }
        }
        return nil
    }

    private static func session(_ reply: Reply) -> Session? {
        guard reply.amoor == 1, (1...20).contains(reply.exercises.count) else { return nil }
        let exercises = reply.exercises.compactMap { entry -> Exercise? in
            guard (1...20).contains(entry.sets), (1...600).contains(entry.reps),
                  entry.weightKg.map({ (0...1000).contains($0) }) ?? true, entry.rir.map({ (0...10).contains($0) }) ?? true,
                  (0...900).contains(entry.restSeconds ?? 90) else { return nil }
            return Exercise(name: entry.name, sets: entry.sets, reps: entry.reps, weightKg: entry.weightKg, rir: entry.rir, restSeconds: entry.restSeconds ?? 90)
        }
        // A session with parts that make no sense is not half used.
        guard exercises.count == reply.exercises.count else { return nil }
        return Session(title: String((reply.title ?? "").prefix(80)), exercises: exercises)
    }

    /// The session as a plan the app can start, and the names it has no exercise for.
    public static func plan(_ session: Session, catalog: [ExerciseDefinition]) -> (plan: WorkoutPlan, unknown: [String]) {
        func key(_ name: String) -> String { name.lowercased().filter { $0.isLetter || $0.isNumber } }
        var byName: [String: String] = [:]
        for exercise in catalog {
            for name in [exercise.id, exercise.en, exercise.hy] where byName[key(name)] == nil { byName[key(name)] = exercise.id }
        }
        var items: [PlannedExercise] = [], unknown: [String] = [], used = Set<String>()
        for exercise in session.exercises {
            guard let id = byName[key(exercise.name)], used.insert(id).inserted else { unknown.append(exercise.name); continue }
            items.append(PlannedExercise(id: id, sets: exercise.sets, low: Double(exercise.reps), high: Double(exercise.reps), rir: exercise.rir,
                                         rest: exercise.restSeconds, load: exercise.weightKg, amount: Double(exercise.reps), amounts: nil, reason: "imported", style: nil))
        }
        return (WorkoutPlan(items: items), unknown)
    }

    /// Everything another AI needs to plan a session, and the form of its answer.
    public static func briefing(data: TrainingData, exercises: [ExerciseDefinition], today: WorkoutCheckIn? = nil, now: Date = Date(), muscles: (String) -> [String]) -> String {
        let preferences = data.trainingPreferences
        let goal = AIWorkout.goal(of: data)
        var lines = [
            "# My training, for planning my next workout",
            "",
            "Plan one gym session for me, as described under Today. I may add wishes of my own.",
            "When the session is settled, end your answer with one JSON code block in exactly this form, so I can copy it into my app Amoor:",
            "",
            "```json",
            example,
            "```",
            "",
            "Use exercise names exactly as listed below. Weights are in kilograms; leave weightKg out for bodyweight. For holds, reps is seconds. At most 20 exercises.",
            "",
            "## About me",
            "- Goal: \(goal)",
            "- Usual session: \(preferences.minutes) minutes"
        ]
        if let today {
            let effort = ["low": "easy", "high": "hard"][today.energy] ?? "normal"
            lines += ["", "## Today", "- Time: \(today.minutes) minutes", "- Effort: \(effort)",
                      "- Train: " + (today.targets.map { "only \($0.joined(separator: ", "))" } ?? "full body")]
            if !today.sore.isEmpty { lines.append("- Sore, avoid: \(today.sore.joined(separator: ", "))") }
            if today.dumbbellsToday { lines.append("- Dumbbells are at hand") }
            if today.energy == "high" { lines.append("- \(AIWorkout.hardDay)") }
            lines += ["", "## Always"]
        }
        let priorities = preferences.priorities.flatMap(\.muscles).sorted()
        if !priorities.isEmpty { lines.append("- Priority muscles: \(priorities.joined(separator: ", "))") }
        if !preferences.equipment.isEmpty { lines.append("- Equipment: \(preferences.equipment)") }
        if !preferences.excluded.isEmpty { lines.append("- Never suggest: \(preferences.excluded.joined(separator: ", "))") }

        let gaining = AIWorkout.gaining(data, now: now)
        if !gaining.isEmpty {
            lines += ["", "## Gaining weight"] + gaining.map { "- \($0)" }
            if let gain = WeightGain(data: data, now: now) {
                lines.append("- If food comes up: 1.6–2.2 g of protein per kg a day (\(gain.protein.lowerBound)–\(gain.protein.upperBound) g for me) and 10–20% more energy than I burn. A larger surplus mostly adds fat.")
            }
        }

        let weights = data.series(.weights, field: "kg").suffix(10)
        if !weights.isEmpty {
            lines += ["", "## Body weight (kg)"] + weights.map { "- \($0.day): \(AIWorkout.number($0.value))" }
        }

        let nights = data.series(.sleep, field: "hours").filter { $0.day >= MetricService.day(now.addingTimeInterval(-6 * 86_400)) }
        if !nights.isEmpty {
            lines += ["", "## Sleep (hours, on the day of waking)"] + nights.map { "- \($0.day): \(AIWorkout.number($0.value))" }
        }

        let names = Dictionary(exercises.map { ($0.id, $0.en) }) { first, _ in first }
        lines += ["", "## How to use my history",
                  "Sets read as weight x reps @ reps left in reserve. Choose each weight, rep and set count from the last times I did the exercise: "
                  + "add weight or reps where I had more in reserve than planned, hold or lower it where I reached failure or missed reps, "
                  + "and spare muscles I trained hard in the last two days."]
        if let planned = AIWorkout.plannedNext(data, now: now) { lines += ["", "## Planned next", planned] }
        lines += ["", "## Workouts of the past 7 days"]
        let week = data.workouts.filter { $0.status == .completed && now.timeIntervalSince($0.startedAt) < 7 * 86_400 }.sorted { $0.startedAt < $1.startedAt }
        if week.isEmpty { lines.append("None.") }
        for workout in week {
            let minutes = workout.finishedAt.map { Int(($0.timeIntervalSince(workout.startedAt) / 60).rounded()) } ?? 0
            lines.append("### \(MetricService.day(workout.startedAt))" + (minutes > 0 ? " (\(minutes) min)" : ""))
            if let note = workout.note, !note.isEmpty { lines.append("Note: \(note)") }
            for exercise in workout.exercises {
                let sets = AIWorkout.history(of: exercise)
                guard !sets.isEmpty else { continue }
                let note = exercise.note.flatMap { $0.isEmpty ? nil : " (note: \($0))" } ?? ""
                lines.append("- \(names[exercise.definition.id] ?? exercise.definition.en): \(sets)\(note)")
            }
        }

        let older = AIWorkout.latest(in: data, since: 90, now: now).values.filter { $0.ago >= 7 }
            .sorted { ($0.ago, $0.exercise.definition.en) < ($1.ago, $1.exercise.definition.en) }
        if !older.isEmpty {
            lines += ["", "## Last time for other exercises (past 3 months)"]
            for last in older.prefix(40) {
                lines.append("- \(names[last.exercise.definition.id] ?? last.exercise.definition.en), \(last.ago) days ago: \(AIWorkout.history(of: last.exercise))")
            }
        }

        lines += ["", "## Principles I follow", data.coachingRules, "", "## Exercises to choose from (name: muscles)"]
        for exercise in exercises.sorted(by: { $0.en < $1.en }) {
            let trained = muscles(exercise.id)
            lines.append("- \(exercise.en)" + (trained.isEmpty ? "" : ": \(trained.joined(separator: ", "))"))
        }
        return lines.joined(separator: "\n")
    }
}
