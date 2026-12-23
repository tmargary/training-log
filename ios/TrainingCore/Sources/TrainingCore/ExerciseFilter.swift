import Foundation

/// Finds exercises by name, equipment and muscle. Exercises that mainly train the muscle come first.
public struct ExerciseFilter: Equatable, Sendable {
    public var query: String
    public var muscle: String?

    public init(query: String = "", muscle: String? = nil) {
        self.query = query
        self.muscle = muscle
    }

    public var isActive: Bool { muscle != nil || !query.trimmingCharacters(in: .whitespaces).isEmpty }

    /// `library` holds exercises that are only listed while filtering, after the ones from the catalog.
    public func apply(to catalog: [ExerciseDefinition], library: [ExerciseDefinition] = [], profiles: [String: ExerciseProfile],
                      language: TrainingLanguage) -> [ExerciseDefinition] {
        let words = Self.key(query).split(separator: " ").map { Self.abbreviations[String($0)] ?? String($0) }
        func matching(_ exercises: [ExerciseDefinition]) -> [ExerciseDefinition] {
            exercises.compactMap { exercise -> (exercise: ExerciseDefinition, role: Double)? in
                let profile = profiles[exercise.id]
                let role = muscle.map { profile?.roles[$0] ?? 0 } ?? 1
                guard role > 0 else { return nil }
                if !words.isEmpty {
                    let text = Self.key([exercise.id, exercise.en, exercise.hy, profile?.search ?? ""].joined(separator: " "))
                    guard words.allSatisfy(text.contains) else { return nil }
                }
                return (exercise, role)
            }.sorted { first, second in
                if first.role != second.role { return first.role > second.role }
                return first.exercise.name(language).localizedStandardCompare(second.exercise.name(language)) == .orderedAscending
            }.map(\.exercise)
        }
        return matching(catalog) + (isActive ? matching(library) : [])
    }

    private static let abbreviations = ["db": "dumbbell", "bb": "barbell"]

    private static func key(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).replacingOccurrences(of: "[\\s_()‐‑–—-]+", with: " ", options: .regularExpression)
    }
}
