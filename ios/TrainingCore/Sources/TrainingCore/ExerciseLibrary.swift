import Foundation

/// An exercise of the RepDB library, beyond the ones the planner suggests.
public struct LibraryExercise: Decodable, Sendable {
    public let id: String
    public let en: String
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

    public var definition: ExerciseDefinition { ExerciseDefinition(id: id, en: en, hy: en, unit: unit) }

    public var profile: ExerciseProfile {
        ExerciseProfile(roles: roles, pattern: "", area: "", demand: 1, bodyweight: bodyweight, dumbbell: false, increment: increment, bar: nil,
                        noEstimate: noEstimate, frames: frames, range: [8, 12], formHy: "", formEn: "", mistakesHy: "", mistakesEn: "", video: "", search: search, bothSides: nil)
    }
}
