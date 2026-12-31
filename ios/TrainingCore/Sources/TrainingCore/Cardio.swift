import Foundation

/// How the time of an exercise is typed and shown. Records always hold seconds.
public enum TimeUnit: String, CaseIterable, Sendable {
    case seconds = "s", minutes = "min"

    /// Seconds that one tap adds or removes.
    public var step: Double { self == .minutes ? 60 : 5 }

    public func label(_ language: TrainingLanguage) -> String {
        self == .minutes ? language.text("Minutes", "Րոպե") : ExerciseUnit.s.label(language)
    }

    /// Seconds from typed text. Minutes are read as `12`, `12.5` or `12:30`. Nil when the text is none of them.
    public func seconds(from text: String) -> Double? {
        guard self == .minutes else { return Double(userInput: text) }
        let parts = text.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return Double(userInput: text).map { ($0 * 60).rounded() } }
        guard let minutes = Int(parts[0]), let seconds = Int(parts[1]), minutes >= 0, (0..<60).contains(seconds) else { return nil }
        return Double(minutes) * 60 + Double(seconds)
    }

    /// Text that `seconds(from:)` reads back, such as `20` or `6:11`.
    public func text(_ seconds: Double) -> String {
        // Anything longer than a day is refused later, so its text only has to stay readable.
        guard self == .minutes, seconds.magnitude < 1_000_000 else { return seconds.rounded() == seconds ? String(format: "%.0f", seconds) : String(seconds) }
        let whole = Int(seconds.rounded())
        return whole % 60 == 0 ? String(whole / 60) : String(format: "%d:%02d", whole / 60, whole % 60)
    }
}

/// What a cardio machine is set to, beside the time spent on it.
public enum CardioLevel: String, Sendable {
    /// The number on the machine, for resistance or steps.
    case level
    /// Percent.
    case incline
    /// Kilometres per hour.
    case speed

    public static let range = 0.0...100.0
    /// What one tap adds or removes.
    public var step: Double { self == .speed ? 0.5 : 1 }

    public func label(_ language: TrainingLanguage) -> String {
        switch self {
        case .level: language.text("Level", "Մակարդակ")
        case .incline: language.text("Incline, %", "Թեքություն, %")
        case .speed: language.text("Speed, km/h", "Արագություն, կմ/ժ")
        }
    }

    /// The value in a sentence, such as `level 8`. The number arrives ready to show.
    public func text(_ number: String, _ language: TrainingLanguage) -> String {
        switch self {
        case .level: language.text("level \(number)", "մակարդակ \(number)")
        case .incline: language.text("\(number)% incline", "\(number)% թեքություն")
        case .speed: language.text("\(number) km/h", "\(number) կմ/ժ")
        }
    }
}

/// Exercises done for minutes at a steady effort. Holds and short bursts, such as planks and battle ropes, are counted in seconds.
public enum Cardio {
    private static let levels: [String: CardioLevel?] = [
        "repdb-stationary-bike": .level, "repdb-air-bike": .level, "repdb-elliptical-trainer": .level, "repdb-stair-climber": .level,
        "repdb-rowing-machine": .level, "repdb-ski-erg": .level, "repdb-incline-treadmill-walk": .incline, "repdb-treadmill-running": .speed,
        "repdb-running": nil, "repdb-walking": nil, "repdb-cycling": nil
    ]

    public static func contains(_ id: String) -> Bool { levels.keys.contains(id) }
    /// Nil outdoors, where nothing is set.
    public static func level(of id: String) -> CardioLevel? { levels[id] ?? nil }
    static func timeUnit(of id: String) -> TimeUnit { contains(id) ? .minutes : .seconds }
}

public extension TrainingData {
    /// Minutes or seconds for a timed exercise: the user's choice, then what suits it.
    func timeUnit(for id: String) -> TimeUnit { exercisePreferences(for: id).timeUnit ?? Cardio.timeUnit(of: id) }
}
