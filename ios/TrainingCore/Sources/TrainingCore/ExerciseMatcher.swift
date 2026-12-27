import Foundation

/// Finds the known exercise that another app's name stands for, such as "Lat Pull Down" for "Wide-Grip Lat Pulldown".
public struct ExerciseMatcher: Sendable {
    public struct Match: Equatable, Identifiable, Sendable {
        public let link: ExerciseLink
        /// How much of both names agrees, from 0 to 1.
        public let score: Double
        public var id: String { link.target.id }
        /// Sure enough to be chosen in advance, with no other exercise as close. The user still confirms it.
        public fileprivate(set) var isLikely = false
    }

    private struct Candidate: Sendable {
        let definition: ExerciseDefinition
        let names: [ExerciseName]
    }

    public static let threshold = 0.6
    private static let likely = 0.85, lead = 0.05
    private let candidates: [Candidate]

    /// `aliases` maps other names of an exercise to its identifier.
    public init(candidates: [ExerciseDefinition], aliases: [String: String] = [:]) {
        let otherNames = Dictionary(grouping: aliases.keys) { aliases[$0] ?? "" }
        self.candidates = candidates.map { definition in
            let names = [definition.en, definition.hy, definition.id] + (otherNames[definition.id] ?? [])
            return Candidate(definition: definition, names: Array(Set(names.map(ExerciseName.init))))
        }
    }

    func contains(_ id: String) -> Bool { candidates.contains { $0.definition.id == id } }

    /// The closest exercises that count their sets the same way, best first.
    public func matches(for exercise: ExerciseDefinition, limit: Int = 3) -> [Match] {
        let name = ExerciseName(exercise.en)
        var found = Array(candidates.compactMap { candidate -> Match? in
            guard candidate.definition.id != exercise.id, exercise.unit.isConvertible(to: candidate.definition.unit),
                  let best = Self.best(name, candidate), best.score >= Self.threshold else { return nil }
            return best
        }.sorted { ($0.score, $1.id) > ($1.score, $0.id) }.prefix(max(limit, 2)))
        if let best = found.first {
            let isClear = found.count < 2 || best.score - found[1].score > Self.lead
            found[0].isLikely = best.score == 1 || (best.score >= Self.likely && isClear)
        }
        return Array(found.prefix(limit))
    }

    /// The exercises whose movement is closest to one that goes by these names, best first. Unlike `matches`, another
    /// implement or position is no obstacle: a dumbbell row stands for a kettlebell row. Those that train the same
    /// `muscles` come before others.
    public func closest(to names: [String], muscles: Set<String> = [], profiles: [String: ExerciseProfile] = [:], limit: Int = 1, atLeast minimum: Double = threshold) -> [Match] {
        let names = names.map(ExerciseName.init)
        return Array(candidates.compactMap { candidate -> Match? in
            let closeness = names.lazy.flatMap { name in candidate.names.lazy.map(name.closeness) }.max() ?? 0
            let score = closeness + 0.3 * Self.overlap(muscles, profiles[candidate.definition.id]?.roles ?? [:])
            return score >= minimum ? Match(link: ExerciseLink(target: candidate.definition), score: score) : nil
        }.sorted { ($0.score, $1.id) > ($1.score, $0.id) }.prefix(limit))
    }

    private static func overlap(_ muscles: Set<String>, _ roles: [String: Double]) -> Double {
        let main = Set(roles.filter { $0.value >= 1 }.keys), all = main.union(muscles)
        return all.isEmpty ? 0 : Double(main.intersection(muscles).count) / Double(all.count)
    }

    /// Whether the names rule out that both mean one exercise, such as one with a barbell and one with a cable.
    static func contradict(_ first: String, _ second: String) -> Bool { ExerciseName(first).contradicts(ExerciseName(second)) }

    /// The link for an exercise that the user picked, with the style that only the old name mentions.
    public static func link(_ exercise: ExerciseDefinition, to target: ExerciseDefinition) -> ExerciseLink {
        let candidate = Candidate(definition: target, names: [target.en, target.id].map(ExerciseName.init))
        return best(ExerciseName(exercise.en), candidate)?.link ?? ExerciseLink(target: target)
    }

    private static func best(_ name: ExerciseName, _ candidate: Candidate) -> Match? {
        candidate.names.compactMap { other -> Match? in
            guard let similarity = name.similarity(to: other) else { return nil }
            let style = SetStyle.options(for: candidate.definition.unit).contains(similarity.style) ? similarity.style : .standard
            return Match(link: ExerciseLink(target: candidate.definition, style: style), score: similarity.score)
        }.max { $0.score < $1.score }
    }
}

public extension ExerciseUnit {
    /// Whether amounts keep their meaning in the other unit. Seconds never become repetitions.
    func isConvertible(to other: ExerciseUnit) -> Bool {
        let counted: Set<ExerciseUnit> = [.reps, .side]
        return self == other || (counted.contains(self) && counted.contains(other))
    }
}

/// The words of an exercise name in one spelling, so that names from different apps can be compared.
struct ExerciseName: Hashable, Sendable {
    let words: Set<String>

    init(_ text: String) {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        var words = folded.split { !$0.isLetter && !$0.isNumber }.map { Self.singular(String($0)) }
        for (phrase, replacement) in Self.phrases { words = Self.replacing(phrase, with: replacement, in: words) }
        self.words = Set(words).subtracting(Self.ignored)
    }

    /// Nil when the names contradict each other, such as incline and decline.
    func similarity(to other: ExerciseName) -> (score: Double, style: SetStyle)? {
        guard !words.isEmpty, !other.words.isEmpty else { return nil }
        // A style that only this name mentions belongs to the sets, not to the exercise.
        let style = SetStyle.allCases.first { words.contains($0.rawValue) && !other.words.contains($0.rawValue) } ?? .standard
        let own = words.subtracting([style.rawValue])
        guard !own.isEmpty, own.intersection(Self.styles).isSubset(of: other.words),
              !other.words.contains(SetStyle.single.rawValue) || own.contains(SetStyle.single.rawValue) else { return nil }
        guard !Self.contradict(own, other.words, in: Self.exclusive),
              own.intersection(Self.decisive) == other.words.intersection(Self.decisive) else { return nil }
        return (Self.shared(own, other.words) * (style == .standard ? 1 : 0.95), style)
    }

    /// How much of both names agrees on the movement, whatever it is done with. 0 when they name different limbs.
    func closeness(to other: ExerciseName) -> Double {
        words.isEmpty || other.words.isEmpty || Self.contradict(words, other.words, in: Self.limbs) ? 0 : Self.shared(words, other.words)
    }

    func contradicts(_ other: ExerciseName) -> Bool { Self.contradict(words, other.words, in: Self.exclusive) }

    private static func contradict(_ first: Set<String>, _ second: Set<String>, in groups: [Set<String>]) -> Bool {
        groups.contains { group in
            let first = first.intersection(group), second = second.intersection(group)
            return !first.isEmpty && !second.isEmpty && first.isDisjoint(with: second)
        }
    }

    private static func shared(_ first: Set<String>, _ second: Set<String>) -> Double {
        func weight(_ words: Set<String>) -> Double { words.reduce(0) { $0 + (minor.contains($1) ? 0.4 : 1) } }
        return 2 * weight(first.intersection(second)) / (weight(first) + weight(second))
    }

    private static let styles = Set(SetStyle.allCases.map(\.rawValue))
    private static let equipment: Set<String> = ["barbell", "dumbbell", "kettlebell", "cable", "machine", "band", "ezbar", "bodyweight", "smith"]
    private static let positions: Set<String> = ["seated", "standing", "lying", "kneeling", "hanging", "prone"]
    private static let limbs: [Set<String>] = [["leg", "arm", "calf"], ["biceps", "triceps"]]
    /// Words that rule each other out.
    private static let exclusive: [Set<String>] = [
        ["barbell", "dumbbell", "kettlebell", "cable", "machine", "band", "ezbar", "bodyweight"],
        ["dumbbell", "kettlebell", "cable", "band", "ezbar", "bodyweight", "smith"],
        positions, ["wide", "narrow"],
    ] + limbs
    /// Words that make it a different exercise when only one name has them.
    private static let decisive: Set<String> = ["incline", "decline", "reverse", "front", "side", "hammer", "goblet", "romanian", "bulgarian", "sumo", "assisted", "overhead"]
    /// Words that often go unsaid.
    private static let minor = equipment.union(positions).union(styles).union(["neutral", "supported", "plateloaded", "bentover"])
    private static let ignored: Set<String> = ["the", "with", "on", "and", "a", "an", "of", "for", "in", "to", "using", "grip", "exercise", "flat", "horizontal", "stance"]
    private static let unchanged: Set<String> = ["triceps", "biceps"]

    private static func singular(_ word: String) -> String {
        if word == "ups" { return "up" }
        if ["ches", "shes", "sses"].contains(where: word.hasSuffix) { return String(word.dropLast(2)) }
        guard word.count > 3, word.hasSuffix("s"), !word.hasSuffix("ss"), !unchanged.contains(word) else { return word }
        return String(word.dropLast())
    }

    /// Spellings of the same thing, applied in order to singular words.
    private static let phrases: [(phrase: [String], replacement: [String])] = spellings.map { spelling in
        (spelling.key.split(separator: " ").map(String.init), spelling.value.split(separator: " ").map(String.init))
    }

    private static let spellings: KeyValuePairs<String, String> = [
        "db": "dumbbell", "bb": "barbell", "kb": "kettlebell", "bw": "bodyweight", "ohp": "shoulder press", "rdl": "romanian deadlift", "sldl": "stiff leg deadlift",
        "tricep": "triceps", "bicep": "biceps", "flye": "fly", "dec": "deck", "abductor": "abduction", "adductor": "adduction",
        "pull down": "pulldown", "push down": "pushdown", "press down": "pushdown", "pressdown": "pushdown", "pull up": "pullup", "chin up": "chinup",
        "push up": "pushup", "press up": "pushup", "sit up": "situp", "step up": "stepup", "pull over": "pullover", "dead lift": "deadlift",
        "t bar": "tbar", "ez bar": "ezbar", "ez": "ezbar", "trap bar": "trapbar", "hex bar": "trapbar", "skull crusher": "skullcrusher",
        "bent over": "bentover", "iso lateral": "isolateral", "plate loaded": "plateloaded", "smith machine": "smith", "over head": "overhead",
        "single arm": "single", "single leg": "single", "single legged": "single", "single armed": "single", "one arm": "single", "one leg": "single",
        "one armed": "single", "one legged": "single", "unilateral": "single", "close": "narrow", "narrow neutral": "neutral",
        "overhead press": "shoulder press", "military press": "shoulder press", "hamstring curl": "leg curl", "quad extension": "leg extension",
        "butterfly": "pec deck", "chest fly machine": "pec deck", "rear delt fly": "reverse fly", "calve": "calf",
    ]

    private static func replacing(_ phrase: [String], with replacement: [String], in words: [String]) -> [String] {
        var result: [String] = [], index = 0
        while index < words.count {
            if words[index...].starts(with: phrase) { result += replacement; index += phrase.count }
            else { result.append(words[index]); index += 1 }
        }
        return result
    }
}
