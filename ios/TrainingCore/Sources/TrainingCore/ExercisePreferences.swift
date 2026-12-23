import Foundation

/// Per-exercise planning preferences, stored in the settings fields the web app uses (`inc`, `suggestLess`).
public struct ExercisePreferences: Equatable, Sendable {
    public static let incrementRange = 0.0...20.0
    public var increment: Double?
    public var suggestLess: Bool

    public init(increment: Double? = nil, suggestLess: Bool = false) {
        self.increment = increment
        self.suggestLess = suggestLess
    }
}

public extension TrainingData {
    func exercisePreferences(for id: String) -> ExercisePreferences {
        let settings = records("settings")
        return ExercisePreferences(increment: settings["inc"]?[id].number,
                                   suggestLess: settings["suggestLess"]?.array?.contains(.string(id)) ?? false)
    }

    mutating func setExercisePreferences(_ preferences: ExercisePreferences, for id: String) throws {
        if let increment = preferences.increment, !ExercisePreferences.incrementRange.contains(increment) {
            throw DataError.invalid("weight step (0–20 kg)")
        }
        let settings = records("settings")
        var increments = settings["inc"]?.object ?? [:]
        increments[id] = preferences.increment.map(JSONValue.numeric)
        var lessOften = settings["suggestLess"]?.array ?? []
        lessOften.removeAll { $0 == .string(id) }
        if preferences.suggestLess { lessOften.append(.string(id)) }
        setRecord(.object(increments), id: "inc", collection: "settings")
        setRecord(.array(lessOften), id: "suggestLess", collection: "settings")
    }
}
