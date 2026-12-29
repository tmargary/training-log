import Foundation

/// Finds exercises by name, equipment and muscles. With several muscles an exercise needs only one of them, and those that
/// train most of the chosen ones come first.
public struct ExerciseFilter: Equatable, Sendable {
    public var query: String
    public var muscles: [String]

    public init(query: String = "", muscles: [String] = []) {
        self.query = query
        self.muscles = muscles
    }

    public var isActive: Bool { !muscles.isEmpty || !query.trimmingCharacters(in: .whitespaces).isEmpty }

    /// `library` holds exercises that are only listed while filtering, after the ones from the catalog.
    public func apply(to catalog: [ExerciseDefinition], library: [ExerciseDefinition] = [], profiles: [String: ExerciseProfile],
                      language: TrainingLanguage) -> [ExerciseDefinition] {
        let words = Self.key(query).split(separator: " ").map { Self.abbreviations[String($0)] ?? String($0) }
        func matching(_ exercises: [ExerciseDefinition]) -> [ExerciseDefinition] {
            exercises.compactMap { exercise -> (exercise: ExerciseDefinition, role: Double)? in
                let profile = profiles[exercise.id]
                let role = muscles.isEmpty ? 1 : muscles.reduce(0) { $0 + (profile?.roles[$1] ?? 0) }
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
