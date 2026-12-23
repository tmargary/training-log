import ActivityKit
import Foundation

/// What the Live Activity shows. Text arrives ready to display, so the widget needs no training rules.
struct WorkoutActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Next exercise, or nil when every planned set is logged.
        var exercise: String?
        /// Such as `Set 3 of 4 · 60 kg × 8`.
        var detail: String?
        /// Identifies the set the Log button is about, so a repeated tap cannot log another one.
        var setID: String?
        var loggedSets: Int
        var totalSets: Int
        var restStart: Date?
        var restEnd: Date?
        var isHold: Bool
        var language: String

        /// Whether a countdown is still running at the given time.
        func isCounting(at date: Date) -> Bool { restEnd.map { $0 > date } ?? false }
        func text(_ english: String, _ armenian: String) -> String { language == "hy" ? armenian : english }
    }

    let workoutID: String
    let startedAt: Date
}

enum WorkoutLink {
    /// Opens the current workout when the Live Activity is tapped.
    static let workout = URL(string: "traininglog://workout")
}
