import Foundation

public extension WorkoutSession {
    static let bodyWeightRange = 30.0...250.0
    static let sleepRange = 0.0...24.0
    /// A workout without activity for this long was probably left open by mistake.
    static let staleInterval: TimeInterval = 6 * 3600

    /// The web app stores these fields as the typed text, native edits as numbers. Both are read.
    var bodyWeightKg: Double? { vital("bw") }
    var sleepHours: Double? { vital("sleep") }

    var lastActivity: Date { exercises.flatMap(\.sets).compactMap(\.loggedAt).reduce(startedAt, max) }

    func isStale(at now: Date = Date()) -> Bool {
        status == .active && now.timeIntervalSince(lastActivity) > Self.staleInterval
    }

    mutating func updateVitals(bodyWeightKg: Double?, sleepHours: Double?, at: Date = Date()) throws {
        if let bodyWeightKg, !Self.bodyWeightRange.contains(bodyWeightKg) { throw DataError.invalid("body weight (30–250 kg)") }
        if let sleepHours, !Self.sleepRange.contains(sleepHours) { throw DataError.invalid("sleep (0–24 hours)") }
        var record = webRecord?.object ?? [:]
        record["bw"] = bodyWeightKg.map(JSONValue.numeric)
        record["sleep"] = sleepHours.map(JSONValue.numeric)
        webRecord = record.isEmpty ? nil : .object(record)
        change(at: at)
    }

    private func vital(_ key: String) -> Double? {
        guard let value = webRecord?[key] else { return nil }
        return value.number ?? value.string.flatMap(Double.init(userInput:))
    }
}

public extension TrainingData {
    /// Finishes the active workout and records its body weight as that day's weigh-in, as the web app does, and its sleep.
    /// Returns the finished workout's identifier.
    @discardableResult
    mutating func finishActiveWorkout(at: Date = Date()) throws -> UUID {
        guard let index = workouts.firstIndex(where: { $0.status == .active }) else { throw WorkoutError.finished }
        try workouts[index].finish(at: at)
        let workout = workouts[index]
        if let weight = workout.bodyWeightKg, WorkoutSession.bodyWeightRange.contains(weight) {
            let day = workout.webRecord?["date"].string ?? MetricService.day(workout.startedAt)
            var record = records("weights")[day]?.object ?? [:]
            record["date"] = .string(day)
            record["kg"] = .numeric((weight * 10).rounded() / 10)
            record["src"] = .string("gym")
            setRecord(.object(record), id: day, collection: "weights")
        }
        // Sleep typed for a workout is that night's, unless the night is already known.
        if let hours = workout.sleepHours, hours > 0, WorkoutSession.sleepRange.contains(hours) {
            let day = workout.webRecord?["date"].string ?? MetricService.day(workout.startedAt)
            if records("sleep")[day] == nil {
                setRecord(.object(["date": .string(day), "hours": .numeric(hours)]), id: day, collection: "sleep")
            }
        }
        return workout.id
    }
}
