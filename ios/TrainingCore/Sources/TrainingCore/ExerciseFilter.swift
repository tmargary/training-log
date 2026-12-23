import Foundation

/// Finds catalog exercises by name and muscle. Exercises that mainly train the muscle come first.
public struct ExerciseFilter: Equatable, Sendable {
    public var query: String
    public var muscle: String?

    public init(query: String = "", muscle: String? = nil) {
        self.query = query
        self.muscle = muscle
    }

    public func apply(to catalog: [ExerciseDefinition], profiles: [String: ExerciseProfile], language: TrainingLanguage) -> [ExerciseDefinition] {
        func role(_ exercise: ExerciseDefinition) -> Double {
            guard let muscle else { return 1 }
            return profiles[exercise.id]?.roles[muscle] ?? 0
        }
        return catalog
            .filter { $0.matches(query) && role($0) > 0 }
            .sorted { first, second in
                let roles = (role(first), role(second))
                if roles.0 != roles.1 { return roles.0 > roles.1 }
                return first.name(language).localizedStandardCompare(second.name(language)) == .orderedAscending
            }
    }
}
