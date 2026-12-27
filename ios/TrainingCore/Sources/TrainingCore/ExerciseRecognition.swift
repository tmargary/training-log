import Foundation

/// Tells whether a new name stands for a known exercise, and otherwise which known one moves most like it, so that the
/// new exercise starts out with its muscles and pictures. Names are compared here; a language model can add to that what
/// a name means.
public struct ExerciseRecognition: Sendable {
    /// What the model says about a name.
    public struct Description: Sendable {
        public let otherNames: [String]
        public let muscles: Set<String>

        public init(otherNames: [String], muscles: Set<String>) { self.otherNames = otherNames; self.muscles = muscles }
    }

    public struct Result: Equatable, Sendable {
        /// The known exercise that the name is another word for.
        public let same: ExerciseDefinition?
        /// The app's exercise with the closest movement.
        public let closest: ExerciseDefinition?
    }

    private static let shortlistSize = 12
    /// Names that agree this much settle the closest movement without the model.
    private static let sure = 0.8

    private let known: ExerciseMatcher
    private let illustrated: ExerciseMatcher
    private let profiles: [String: ExerciseProfile]

    /// `known` are all exercises of the user, `builtIn` the app's own ones, whose pictures a new one can show.
    public init(known: [ExerciseDefinition], builtIn: [ExerciseDefinition], profiles: [String: ExerciseProfile], aliases: [String: String]) {
        self.known = ExerciseMatcher(candidates: known, aliases: aliases)
        illustrated = ExerciseMatcher(candidates: builtIn.filter { profiles[$0.id]?.frames.isEmpty == false }, aliases: aliases)
        self.profiles = profiles
    }

    /// Known exercises with a similar name. The first of the names that has any decides.
    public func similar(to names: [String], unit: ExerciseUnit) -> [ExerciseMatcher.Match] {
        names.lazy.map { known.matches(for: ExerciseDefinition(id: "", en: $0, hy: $0, unit: unit)) }.first { !$0.isEmpty } ?? []
    }

    /// The closest movement by name alone.
    public func closest(to names: [String]) -> ExerciseDefinition? { illustrated.closest(to: names).first?.link.target }

    // MARK: With a language model

    public static let describing = "You know every gym exercise by its many names, nicknames and abbreviations. Describe the named exercise. Use plain English names."
    public static let comparing = """
    You compare a gym exercise with a numbered list.
    Two names are the same exercise only when equipment, body position and movement all agree and just the wording differs. \
    A different implement, angle or grip makes it another exercise.
    """

    /// The exercises worth asking the model about, best first.
    public func shortlist(for names: [String], _ description: Description) -> [ExerciseDefinition] {
        known.closest(to: names + description.otherNames, muscles: description.muscles, profiles: profiles, limit: Self.shortlistSize, atLeast: 0.3).map(\.link.target)
    }

    public func question(_ names: [String], _ description: Description, _ shortlist: [ExerciseDefinition]) -> String {
        let others = description.otherNames.isEmpty ? "" : " Also called: \(description.otherNames.joined(separator: ", "))."
        let list = shortlist.enumerated().map { index, exercise in
            let muscles = (profiles[exercise.id]?.roles ?? [:]).filter { $0.value >= 1 }.keys.sorted().joined(separator: ", ")
            return "\(index + 1). \(exercise.en)" + (muscles.isEmpty ? "" : " (\(muscles))")
        }
        return "Exercise: \(names.joined(separator: " / ")).\(others)\nList:\n" + list.joined(separator: "\n")
    }

    /// Turns the model's numbers into exercises. A number outside the list, or a choice that the names rule out, counts for nothing.
    public func result(same: Int, closest: Int, in shortlist: [ExerciseDefinition], for names: [String]) -> Result {
        func pick(_ number: Int) -> ExerciseDefinition? { shortlist.indices.contains(number - 1) ? shortlist[number - 1] : nil }
        let same = pick(same).flatMap { match in names.contains { ExerciseMatcher.contradict($0, match.en) } ? nil : match }
        let byName = illustrated.closest(to: names).first
        let chosen = pick(closest).flatMap { illustrated.contains($0.id) ? $0 : nil }
        return Result(same: same, closest: byName.map({ $0.score >= Self.sure }) == true ? byName?.link.target : chosen ?? byName?.link.target)
    }
}
