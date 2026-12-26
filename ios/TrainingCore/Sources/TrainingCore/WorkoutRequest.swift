import Foundation

/// What a typed request for a workout asks for, in the terms the planner knows.
public struct WorkoutRequest: Equatable, Sendable {
    public var minutes: Int?
    /// Muscle groups to put first.
    public var focus: [TrainingPreferences.Priority]
    /// Nothing but the focus groups.
    public var onlyFocus: Bool
    /// Muscle groups to leave out.
    public var skipped: [TrainingPreferences.Priority]
    public var sparesLowerBack: Bool
    /// "dumbbells" or "bodyweight". Nil keeps the saved equipment.
    public var gear: String?
    /// "low" or "high".
    public var energy: String?

    public init(minutes: Int? = nil, focus: [TrainingPreferences.Priority] = [], onlyFocus: Bool = false,
                skipped: [TrainingPreferences.Priority] = [], sparesLowerBack: Bool = false, gear: String? = nil, energy: String? = nil) {
        self.minutes = minutes
        // A group cannot be wanted and left out at once. Leaving out is the safer reading.
        self.focus = TrainingPreferences.Priority.allCases.filter { focus.contains($0) && !skipped.contains($0) }
        self.onlyFocus = onlyFocus && !self.focus.isEmpty
        self.skipped = TrainingPreferences.Priority.allCases.filter(skipped.contains)
        self.sparesLowerBack = sparesLowerBack
        self.gear = gear
        self.energy = energy
    }

    public var isEmpty: Bool { self == WorkoutRequest() }

    /// Today's check-in with the request applied.
    public func checkIn(from base: WorkoutCheckIn) -> WorkoutCheckIn {
        var result = base
        result.minutes = minutes ?? base.minutes
        result.energy = energy ?? base.energy
        // A request that names no muscles leaves the ones already chosen.
        if !focus.isEmpty {
            result.targets = focus.flatMap(\.muscles)
            result.onlyTargets = onlyFocus ? true : nil
        }
        let skip = skipped.flatMap(\.muscles) + (sparesLowerBack ? ["lowerBack"] : [])
        result.skip = skip.isEmpty ? nil : skip
        result.gear = gear
        result.swaps = [:]
        return result
    }

    /// The length a request names, such as "45 minutes" or "1.5 hours". It is read from the words themselves,
    /// so that no length is ever made up.
    public static func minutes(in text: String) -> Int? {
        let text = text.lowercased()
        func number(before unit: String) -> Double? {
            guard let match = text.range(of: #"\d+([.,]\d+)?[\s-]*(\#(unit))(?![a-z])"#, options: .regularExpression) else { return nil }
            return Double(text[match].prefix { $0.isNumber || $0 == "." || $0 == "," }.replacingOccurrences(of: ",", with: "."))
        }
        let value: Double? = if let minutes = number(before: "minutes|minute|mins|min|m") { minutes }
        else if let hours = number(before: "hours|hour|hrs|hr|h") { hours * 60 }
        else if text.contains("half an hour") || text.contains("half hour") { 30 }
        else if text.contains("an hour and a half") { 90 }
        else if text.contains("an hour") || text.contains("one hour") { 60 }
        else { nil }
        return value.map { Int(min(180, max(10, $0))) }
    }
}

extension WorkoutCheckIn {
    /// What to train, in the words an AI is told.
    var trainingScope: String {
        guard let targets, !targets.isEmpty else { return "full body" }
        let names = targets.joined(separator: ", ")
        return onlyTargets == true ? "only \(names)" : "full body, with these first: \(names)"
    }

    /// The limits of today, in the words an AI is told.
    var limits: [String] {
        var lines: [String] = []
        if !sore.isEmpty { lines.append("Sore, avoid: \(sore.joined(separator: ", "))") }
        if let skip, !skip.isEmpty { lines.append("Leave out: \(skip.joined(separator: ", "))") }
        if gear == "dumbbells" { lines.append("Equipment today: only dumbbells and body weight") }
        if gear == "bodyweight" { lines.append("Equipment today: none, body weight only") }
        return lines
    }
}
