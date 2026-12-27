import Foundation

/// An exercise of the RepDB library, beyond the ones the planner suggests.
public struct LibraryExercise: Decodable, Sendable {
    public let id: String
    public let en: String
    public let hy: String
    public let unit: ExerciseUnit
    public let roles: [String: Double]
    public let bodyweight: Bool
    public let increment: Double
    public let noEstimate: Bool
    /// Web addresses of its pictures.
    public let frames: [String]
    public let search: String
    /// The planner's own exercise for the same movement, which lists show instead.
    public let twin: String?

    public var definition: ExerciseDefinition { ExerciseDefinition(id: id, en: en, hy: hy, unit: unit) }

    public var profile: ExerciseProfile {
        ExerciseProfile(roles: roles, bodyweight: bodyweight, increment: increment, noEstimate: noEstimate, frames: frames, search: search, bothSides: Stretching.hasTwoSides(id))
    }
}

public extension WorkoutSession {
    /// Gives exercises that were logged with only an English name their Armenian one.
    mutating func addArmenianNames(_ names: [String: String]) {
        for index in exercises.indices {
            let old = exercises[index].definition
            guard old.hy == old.en, let name = names[old.id] else { continue }
            exercises[index].definition = ExerciseDefinition(id: old.id, en: old.en, hy: name, unit: old.unit)
        }
    }
}
