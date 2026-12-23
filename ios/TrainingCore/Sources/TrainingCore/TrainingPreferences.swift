import Foundation

/// Answers the planner uses, stored as the free text the web app writes and understands.
public struct TrainingPreferences: Equatable, Sendable {
    /// Equipment answers offered as choices. Other text is kept as the user's own words.
    public enum Equipment: String, CaseIterable, Sendable {
        case gym = "gym", dumbbellsAndBench = "dumbbells only, bench", dumbbells = "dumbbells only", bodyweight = "bodyweight only"
    }

    /// Muscle groups that change a plan when given priority.
    public enum Priority: String, CaseIterable, Sendable {
        case chest, back, calves

        /// The same words the web app looks for.
        fileprivate func matches(_ text: String) -> Bool {
            let words = switch self {
            case .chest: ["chest", "կրծ", "կուրծ"]
            case .back: ["back", "lats", "մեջք"]
            case .calves: ["calves", "calf", "սրունք"]
            }
            return words.contains { text.localizedCaseInsensitiveContains($0) }
        }
    }

    public var equipment: String
    public var days: Int
    public var start: Date
    private var priorityText: String
    private var excludedText: String

    public init(equipment: String = Equipment.gym.rawValue, days: Int = 3, start: Date = Date()) {
        self.equipment = equipment
        self.days = days
        self.start = start
        priorityText = ""
        excludedText = ""
    }

    public var priorities: Set<Priority> { Set(Priority.allCases.filter { $0.matches(priorityText) }) }

    /// Full names of the exercises left out of every plan.
    public var excluded: [String] { Self.parts(excludedText) }

    /// Turns a priority on or off and leaves the user's other words alone.
    public mutating func toggle(_ priority: Priority) {
        var parts = Self.parts(priorityText)
        if priority.matches(priorityText) { parts.removeAll(where: priority.matches) } else { parts.append(priority.rawValue) }
        priorityText = parts.joined(separator: ", ")
    }

    public mutating func exclude(_ name: String) {
        if !excluded.contains(name) { excludedText = (excluded + [name]).joined(separator: ", ") }
    }

    public mutating func include(_ name: String) {
        excludedText = excluded.filter { $0 != name }.joined(separator: ", ")
    }

    private static func parts(_ text: String) -> [String] {
        text.components(separatedBy: CharacterSet(charactersIn: ",;\n")).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    fileprivate var answers: [String: String] {
        ["equipment": equipment, "days": String(days), "priorities": priorityText, "disliked": excludedText, "start": MetricService.day(start)]
    }

    fileprivate init(answers: JSONValue) {
        self.init(equipment: answers["equipment"].string ?? Equipment.gym.rawValue,
                  days: answers["days"].string.flatMap(Int.init) ?? 3,
                  start: answers["start"].string.flatMap(MetricService.date) ?? Date())
        priorityText = answers["priorities"].string ?? ""
        excludedText = answers["disliked"].string ?? ""
    }
}

public extension TrainingData {
    /// False until the preferences are saved once. Weekly goals and routines need them.
    var hasTrainingPreferences: Bool { records("settings")["nativeProfile"] != nil }

    var trainingPreferences: TrainingPreferences { TrainingPreferences(answers: records("settings")["nativeProfile"] ?? .null) }

    /// Replaces these answers and keeps the rest of the profile.
    mutating func setTrainingPreferences(_ preferences: TrainingPreferences) {
        var profile = records("settings")["nativeProfile"]?.object ?? [:]
        for (key, value) in preferences.answers { profile[key] = .string(value) }
        setRecord(.object(profile), id: "nativeProfile", collection: "settings")
    }
}
