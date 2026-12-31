import Foundation

/// An editable draft of a finished workout.
///
/// Changes apply only to `draft`. Nothing reaches storage until `result()` is committed, so cancelling an
/// edit is always safe. `original` lets the store detect that the record changed in the meantime.
public struct WorkoutAmendment: Equatable, Sendable {
    public let original: WorkoutSession
    public private(set) var draft: WorkoutSession

    public init(_ workout: WorkoutSession) throws {
        guard workout.status == .completed else { throw WorkoutError.notFinished }
        original = workout
        draft = workout
    }

    public var hasChanges: Bool { draft != original }

    /// Adds an exercise without sets. It is dropped from the result unless a set is logged for it.
    public mutating func addExercise(_ definition: ExerciseDefinition, at: Date = Date()) {
        var exercise = WorkoutExercise(definition: definition)
        exercise.sets = []
        draft.exercises.append(exercise)
        draft.change(at: at)
    }

    /// New sets take the workout's finish time so history, coverage and analytics keep them on the right day.
    public mutating func addSet(to exerciseID: UUID, weightKg: Double?, amount: Double, rir: Int?, style: SetStyle = .standard, level: Double? = nil, isDrop: Bool = false, at: Date = Date()) throws {
        let index = try draft.exerciseIndex(exerciseID)
        let exercise = draft.exercises[index]
        guard !isDrop || exercise.canAddDropSet else { throw WorkoutError.invalidDrop }
        var set = isDrop ? WorkoutSet.drop() : WorkoutSet()
        try set.log(weightKg: weightKg, amount: amount, rir: rir, style: style, level: level, unit: exercise.definition.unit, at: draft.finishedAt ?? draft.startedAt)
        draft.exercises[index].insert(set)
        draft.change(at: at)
    }

    public mutating func editSet(_ setID: UUID, in exerciseID: UUID, weightKg: Double?, amount: Double, rir: Int?, style: SetStyle? = nil, level: Double? = nil, at: Date = Date()) throws {
        try draft.editSet(exerciseID: exerciseID, setID: setID, weightKg: weightKg, amount: amount, rir: rir, style: style, level: level, at: at)
    }

    public mutating func duplicateSet(_ setID: UUID, in exerciseID: UUID, at: Date = Date()) throws {
        try draft.duplicateSet(exerciseID: exerciseID, setID: setID, at: at)
    }

    public mutating func removeSet(_ setID: UUID, from exerciseID: UUID, at: Date = Date()) throws {
        try draft.removeSet(exerciseID: exerciseID, setID: setID, at: at)
    }

    public mutating func changeExercise(_ id: UUID, to link: ExerciseLink, at: Date = Date()) throws { try draft.changeExercise(id, to: link, at: at) }

    public mutating func removeExercise(_ id: UUID, at: Date = Date()) throws { try draft.removeExercise(id, at: at) }

    public mutating func moveExercise(_ id: UUID, by offset: Int, at: Date = Date()) throws {
        try draft.moveExercise(id, by: offset, at: at)
    }

    public mutating func updateVitals(bodyWeightKg: Double?, sleepHours: Double?, at: Date = Date()) throws {
        try draft.updateVitals(bodyWeightKg: bodyWeightKg, sleepHours: sleepHours, at: at)
    }

    /// Moves the whole workout, keeping its duration and the spacing between sets.
    public mutating func reschedule(to start: Date, now: Date = Date()) throws {
        let offset = start.timeIntervalSince(draft.startedAt)
        guard offset != 0 else { return }
        let finish = (draft.finishedAt ?? draft.startedAt).addingTimeInterval(offset)
        guard finish <= now else { throw WorkoutError.futureDate }
        draft.startedAt = start
        draft.finishedAt = finish
        draft.webRecord = draft.webRecord?.removing(["date", "startedAt", "finishedAt", "firstAt"])
        for exercise in draft.exercises.indices {
            for set in draft.exercises[exercise].sets.indices {
                let loggedAt = draft.exercises[exercise].sets[set].loggedAt
                draft.exercises[exercise].sets[set].loggedAt = loggedAt?.addingTimeInterval(offset)
                draft.exercises[exercise].sets[set].webRecord = draft.exercises[exercise].sets[set].webRecord?.removing(["at"])
            }
        }
        draft.change(at: now)
    }

    /// The workout to store, without exercises that were added here but never received a set.
    public func result() throws -> WorkoutSession {
        var workout = draft
        let known = Set(original.exercises.map(\.id))
        workout.exercises.removeAll { !known.contains($0.id) && $0.sets.isEmpty }
        guard workout.loggedSets > 0 else { throw WorkoutError.emptyWorkout }
        return workout
    }
}

private extension JSONValue {
    /// Drops stale source fields so exports derive them from the edited workout instead.
    func removing(_ keys: [String]) -> JSONValue {
        guard var fields = object else { return self }
        keys.forEach { fields.removeValue(forKey: $0) }
        return .object(fields)
    }
}
