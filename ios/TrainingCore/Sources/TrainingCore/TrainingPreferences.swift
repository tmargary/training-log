import Foundation

/// Answers the planner uses, stored as the free text the web app writes and understands.
public struct TrainingPreferences: Equatable, Sendable {
    /// Equipment answers offered as choices. Other text is kept as the user's own words.
    public enum Equipment: String, CaseIterable, Sendable {
        case gym = "gym", dumbbellsAndBench = "dumbbells only, bench", dumbbells = "dumbbells only", bodyweight = "bodyweight only"
    }

    /// Muscle groups that change a plan when given priority.
    public enum Priority: String, CaseIterable, Codable, Sendable {
        case chest, back, shoulders, arms, core, glutes, legs, calves

        public static let upperBody: [Priority] = [.chest, .back, .shoulders, .arms]
        public static let lowerBody: [Priority] = [.glutes, .legs, .calves]

        /// The muscles of this group, by the names plans use.
        public var muscles: [String] {
            switch self {
            case .chest: ["chest"]
            case .back: ["upperBack", "lats"]
            case .shoulders: ["shoulders"]
            case .arms: ["biceps", "triceps"]
            case .core: ["core"]
            case .glutes: ["glutes"]
            case .legs: ["quads", "hamstrings"]
            case .calves: ["calves"]
            }
        }

        /// The same words the web app looks for.
        fileprivate func matches(_ text: String) -> Bool {
            let words = switch self {
            case .chest: ["chest", "կրծ", "կուրծ"]
            case .back: ["back", "lats", "մեջք"]
            case .shoulders: ["shoulder", "delts", "ուսեր"]
            case .arms: ["arms", "biceps", "triceps", "ձեռք"]
            case .core: ["core", "abs", "կորիզ", "որովայն"]
            case .glutes: ["glute", "հետույք"]
            case .legs: ["legs", "quads", "hamstring", "ոտք"]
            case .calves: ["calves", "calf", "սրունք"]
            }
            return words.contains { text.localizedCaseInsensitiveContains($0) }
        }
    }

    /// Strength trains the main lifts with fewer repetitions and longer rest. Everything else trains for muscle.
    /// Gaining trains like muscle, because what a lean person does differently is eat: see `WeightGain`.
    public enum Goal: String, CaseIterable, Sendable {
        case muscle = "Մկանային զանգված", strength = "Ուժ", gain = "Քաշի ավելացում"
    }

    /// The outline of the body map.
    public enum Figure: Sendable { case male, female }

    /// Offered lengths, together with the user's own when it is another one.
    public static func minuteChoices(including own: Int) -> [Int] { Set([20, 30, 45, 60, 75, 90, 120, own]).sorted() }
    public static let weekChoices = [4, 6, 8, 12, 16, 26]
    private static let minuteRange = 10...180

    public var equipment: String
    public var days: Int
    public var start: Date
    /// Usual length of a workout. Routines are cut to it and suggested workouts begin with it.
    public var minutes: Int
    /// Weeks as a number, empty for no end, or the user's own words such as a date.
    public var duration = ""
    private var goalText = ""
    private var priorityText = ""
    private var excludedText = ""
    private var favoriteText = ""
    private var sexText = ""
    /// Older answers in which the planner also looks for exercises to leave out.
    private var otherText: [String: String] = [:]

    public init(equipment: String = Equipment.gym.rawValue, days: Int = 3, start: Date = Date(), minutes: Int = 60) {
        self.equipment = equipment
        self.days = days
        self.start = start
        self.minutes = minutes
    }

    public var goal: Goal {
        get {
            func isAnswer(_ words: String...) -> Bool { words.contains { goalText.caseInsensitiveCompare($0) == .orderedSame } }
            return isAnswer(Goal.strength.rawValue, "strength") ? .strength : isAnswer(Goal.gain.rawValue, "gain weight") ? .gain : .muscle
        }
        set { if newValue != goal { goalText = newValue.rawValue } }
    }

    public var figure: Figure {
        get { ["կին", "female", "woman"].contains(sexText.trimmingCharacters(in: .whitespaces).lowercased()) ? .female : .male }
        set { if newValue != figure { sexText = newValue == .female ? "Կին" : "Տղամարդ" } }
    }

    public var priorities: Set<Priority> { Set(Priority.allCases.filter { $0.matches(priorityText) }) }

    /// Full names of the exercises left out of every plan.
    public var excluded: [String] { Self.parts(excludedText) }

    /// Full names of the exercises that plans prefer.
    public var favorites: [String] { Self.parts(favoriteText) }

    /// Turns a priority on or off and leaves the user's other words alone.
    public mutating func toggle(_ priority: Priority) {
        var parts = Self.parts(priorityText)
        if priority.matches(priorityText) { parts.removeAll(where: priority.matches) } else { parts.append(priority.rawValue) }
        priorityText = parts.joined(separator: ", ")
    }

    /// Leaves an exercise out of every plan. It cannot stay a favorite.
    public mutating func exclude(_ name: String) {
        Self.remove(name, from: &favoriteText)
        Self.add(name, to: &excludedText)
    }

    public mutating func include(_ name: String) { Self.remove(name, from: &excludedText) }

    /// Prefers an exercise in plans. It cannot stay excluded.
    public mutating func favor(_ name: String) {
        Self.remove(name, from: &excludedText)
        Self.add(name, to: &favoriteText)
    }

    public mutating func unfavor(_ name: String) { Self.remove(name, from: &favoriteText) }

    /// Moves exercises named in older answers to the excluded ones, where they can be seen and changed.
    public mutating func adoptExclusions(from names: [String]) {
        // Longer names first, so "Single-Leg Press" is not taken for "Leg Press".
        for name in names.filter({ !$0.isEmpty }).sorted(by: { $0.count > $1.count }) {
            for (key, text) in otherText where text.localizedCaseInsensitiveContains(name) {
                otherText[key] = text.replacingOccurrences(of: name, with: "", options: .caseInsensitive).trimmingCharacters(in: Self.separators.union(.whitespaces))
                exclude(name)
            }
        }
    }

    private static let separators = CharacterSet(charactersIn: ",;\n")

    private static func parts(_ text: String) -> [String] {
        text.components(separatedBy: separators).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    private static func add(_ name: String, to text: inout String) {
        if !parts(text).contains(name) { text = (parts(text) + [name]).joined(separator: ", ") }
    }

    private static func remove(_ name: String, from text: inout String) {
        if parts(text).contains(name) { text = parts(text).filter { $0 != name }.joined(separator: ", ") }
    }

    fileprivate var answers: [String: String] {
        ["equipment": equipment, "days": String(days), "priorities": priorityText, "disliked": excludedText, "start": MetricService.day(start),
         "goal": goalText, "minutes": String(minutes), "duration": duration, "liked": favoriteText, "sex": sexText].merging(otherText) { answer, _ in answer }
    }

    /// The answers that lists of exercises are kept in.
    fileprivate static let listKeys: Set = ["liked", "disliked"]
    fileprivate static let otherKeys: Set = ["technique", "limits"]
    fileprivate static var keys: Set<String> { Set(TrainingPreferences().answers.keys) }

    fileprivate init(answers: JSONValue) {
        self.init(equipment: answers["equipment"].string ?? Equipment.gym.rawValue,
                  days: answers["days"].string.flatMap(Int.init) ?? 3,
                  start: answers["start"].string.flatMap(MetricService.date) ?? Date())
        if let typed = answers["minutes"].string.flatMap({ Int($0.trimmingCharacters(in: .whitespaces).prefix(while: \.isNumber)) }), Self.minuteRange.contains(typed) { minutes = typed }
        duration = answers["duration"].string ?? ""
        goalText = answers["goal"].string ?? ""
        priorityText = answers["priorities"].string ?? ""
        excludedText = answers["disliked"].string ?? ""
        favoriteText = answers["liked"].string ?? ""
        sexText = answers["sex"].string ?? ""
        for key in Self.otherKeys { otherText[key] = answers[key].string }
    }
}

public extension TrainingData {
    /// False until the preferences are saved once. Weekly goals and routines need them. Exercises can be left out before that.
    var hasTrainingPreferences: Bool {
        guard let profile = records("settings")["nativeProfile"] else { return false }
        return profile.object?.keys.contains { !TrainingPreferences.listKeys.contains($0) } ?? true
    }

    var trainingPreferences: TrainingPreferences { TrainingPreferences(answers: records("settings")["nativeProfile"] ?? .null) }

    /// Replaces these answers and keeps the rest of the profile.
    mutating func setTrainingPreferences(_ preferences: TrainingPreferences) { setAnswers(preferences.answers) }

    /// Stores which exercises plans prefer and leave out, without setting up the other preferences.
    internal mutating func setExerciseLists(of preferences: TrainingPreferences) {
        setAnswers(preferences.answers.filter { TrainingPreferences.listKeys.contains($0.key) })
    }

    private mutating func setAnswers(_ answers: [String: String]) {
        var profile = records("settings")["nativeProfile"]?.object ?? [:]
        for (key, value) in answers { profile[key] = .string(value) }
        setRecord(.object(profile), id: "nativeProfile", collection: "settings")
    }

    /// Answers from the former profile page that nothing uses, by question.
    var unusedAnswers: [String: String] {
        (records("settings")["nativeProfile"]?.object ?? [:]).filter { !TrainingPreferences.keys.contains($0.key) }
            .compactMapValues(\.string).filter { !$0.value.isEmpty }
    }

    /// Deletes those answers. Exercises they name stay excluded and the height stays in use.
    mutating func deleteUnusedAnswers(exerciseNames: [String]) {
        var preferences = trainingPreferences
        preferences.adoptExclusions(from: exerciseNames)
        setTrainingPreferences(preferences)
        if let heightCm { setRecord(.numeric(heightCm), id: "heightCm", collection: "settings") }
        let profile = (records("settings")["nativeProfile"]?.object ?? [:]).filter { TrainingPreferences.keys.contains($0.key) }
        setRecord(.object(profile), id: "nativeProfile", collection: "settings")
    }
}
