import Foundation

/// Per-exercise planning preferences, stored in the settings fields the web app uses (`inc`, `bar`, `suggestLess`),
/// and in `timeUnit`, which the web app keeps and ignores.
public struct ExercisePreferences: Equatable, Sendable {
    public static let incrementRange = 0.0...20.0
    public static let barRange = 5.0...40.0
    public var increment: Double?
    public var bar: Double?
    public var suggestLess: Bool
    /// Set when the user chose minutes or seconds.
    public var timeUnit: TimeUnit?

    public init(increment: Double? = nil, bar: Double? = nil, suggestLess: Bool = false, timeUnit: TimeUnit? = nil) {
        self.increment = increment
        self.bar = bar
        self.suggestLess = suggestLess
        self.timeUnit = timeUnit
    }
}

/// How often plans choose an exercise.
public enum SuggestionFrequency: CaseIterable, Sendable {
    case normal, less, never
}

public extension TrainingData {
    /// `never` comes from the excluded exercises of the training preferences, so both places show the same.
    func suggestionFrequency(of exercise: ExerciseDefinition) -> SuggestionFrequency {
        if !exclusions(of: exercise).isEmpty { return .never }
        return exercisePreferences(for: exercise.id).suggestLess ? .less : .normal
    }

    mutating func setSuggestionFrequency(_ frequency: SuggestionFrequency, of exercise: ExerciseDefinition) throws {
        var preferences = exercisePreferences(for: exercise.id)
        preferences.suggestLess = frequency == .less
        try setExercisePreferences(preferences, for: exercise.id)
        guard (frequency == .never) != (suggestionFrequency(of: exercise) == .never) else { return }
        var training = trainingPreferences
        if frequency == .never { training.exclude(exercise.en) } else { exclusions(of: exercise).forEach { training.include($0) } }
        setExerciseLists(of: training)
    }

    private func exclusions(of exercise: ExerciseDefinition) -> [String] {
        trainingPreferences.excluded.filter { name in [exercise.en, exercise.hy].contains { $0.caseInsensitiveCompare(name) == .orderedSame } }
    }

    func exercisePreferences(for id: String) -> ExercisePreferences {
        let settings = records("settings")
        return ExercisePreferences(increment: settings["inc"]?[id].number,
                                   bar: settings["bar"]?[id].number,
                                   suggestLess: settings["suggestLess"]?.array?.contains(.string(id)) ?? false,
                                   timeUnit: settings["timeUnit"]?[id].string.flatMap(TimeUnit.init(rawValue:)))
    }

    mutating func setExercisePreferences(_ preferences: ExercisePreferences, for id: String) throws {
        if let increment = preferences.increment, !ExercisePreferences.incrementRange.contains(increment) {
            throw DataError.invalid("weight step (0–20 kg)")
        }
        if let bar = preferences.bar, !ExercisePreferences.barRange.contains(bar) {
            throw DataError.invalid("bar weight (5–40 kg)")
        }
        let settings = records("settings")
        for (key, value) in [("inc", preferences.increment), ("bar", preferences.bar)] {
            var values = settings[key]?.object ?? [:]
            values[id] = value.map(JSONValue.numeric)
            setRecord(.object(values), id: key, collection: "settings")
        }
        // Written only once something is chosen, so other backups stay as they are.
        var units = settings["timeUnit"]?.object ?? [:]
        units[id] = preferences.timeUnit.map { .string($0.rawValue) }
        if settings["timeUnit"] != nil || !units.isEmpty { setRecord(.object(units), id: "timeUnit", collection: "settings") }
        var lessOften = settings["suggestLess"]?.array ?? []
        lessOften.removeAll { $0 == .string(id) }
        if preferences.suggestLess { lessOften.append(.string(id)) }
        setRecord(.array(lessOften), id: "suggestLess", collection: "settings")
    }

    /// Exercises that routines always exchange, in the web app's `swaps` setting: the planned identifier and the chosen one.
    var replacements: [String: String] { (records("settings")["swaps"]?.object ?? [:]).compactMapValues(\.string) }

    /// Exchanges an exercise in every later routine. An exercise that already stands for another keeps pointing to that one.
    mutating func replaceAlways(_ id: String, with replacement: String) {
        var swaps = replacements
        let planned = swaps.first { $0.value == id }?.key ?? id
        swaps[planned] = planned == replacement ? nil : replacement
        setRecord(.object(swaps.mapValues(JSONValue.string)), id: "swaps", collection: "settings")
    }

    mutating func removeReplacement(of id: String) {
        var swaps = replacements
        swaps[id] = nil
        setRecord(.object(swaps.mapValues(JSONValue.string)), id: "swaps", collection: "settings")
    }
}
