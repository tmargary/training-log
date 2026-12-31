import ActivityKit
import AppIntents
import SwiftUI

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

// What the widget draws. Shared with the app, so tests can draw it too: the system shows nothing at all when it cannot.

private struct RollingDigits: ViewModifier {
    let countsDown: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.monospacedDigit().contentTransition(reduceMotion ? .identity : .numericText(countsDown: countsDown))
    }
}

extension View {
    /// Rolls digits when they change, like `rollingNumber` in the app. The system times it.
    func rollingDigits(countsDown: Bool = false) -> some View { modifier(RollingDigits(countsDown: countsDown)) }
}

/// The workout on the Lock Screen. The system cuts off whatever is higher than `greatestHeight`, so the text stops growing in time.
struct WorkoutActivityLockScreen: View {
    static let greatestHeight: CGFloat = 160
    let state: WorkoutActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        let counting = !isStale && state.isCounting(at: .now)
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                ActivitySetProgress(state: state)
                Spacer()
                if counting { ActivityCountdown(state: state).font(.title2.bold()).frame(maxWidth: 110, alignment: .trailing) }
                else if state.restEnd != nil {
                    Label(state.isHold ? state.text("Time is up", "Ժամանակն ավարտվեց") : state.text("Rest finished", "Հանգիստն ավարտված է"), systemImage: "checkmark.circle.fill")
                        .font(.subheadline.bold()).foregroundStyle(.mint)
                }
            }
            if counting, let start = state.restStart, let end = state.restEnd, start < end {
                ProgressView(timerInterval: start...end, countsDown: true) { EmptyView() } currentValueLabel: { EmptyView() }.tint(.mint)
            }
            ActivityNextSet(state: state)
            ActivityButtons(state: state, isCounting: counting)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16).padding(.vertical, 10)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

struct ActivitySetProgress: View {
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        Label("\(state.loggedSets)/\(state.totalSets) \(state.text("sets", "մոտեցում"))", systemImage: "dumbbell.fill")
            .font(.subheadline.bold()).rollingDigits().foregroundStyle(.mint)
    }
}

struct ActivityCountdown: View {
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        if let end = state.restEnd {
            Text(timerInterval: min(Date.now, end)...end, countsDown: true).rollingDigits(countsDown: true).multilineTextAlignment(.trailing)
        }
    }
}

struct ActivityNextSet: View {
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(state.exercise ?? state.text("All sets logged", "Բոլոր մոտեցումները գրանցված են")).font(.headline).lineLimit(1)
            if let detail = state.detail { Text(detail).font(.subheadline).rollingDigits().foregroundStyle(.white.opacity(0.75)).lineLimit(1) }
        }
    }
}

struct ActivityButtons: View {
    let state: WorkoutActivityAttributes.ContentState
    let isCounting: Bool

    var body: some View {
        HStack(spacing: 8) {
            if let id = state.setID {
                Button(intent: LogSetFromActivityIntent(setID: id)) {
                    Label(state.text("Log set", "Գրանցել"), systemImage: "checkmark").frame(maxWidth: .infinity)
                }.tint(.mint)
            }
            if isCounting {
                if !state.isHold {
                    Button(intent: ExtendRestIntent()) { Text("+30 " + state.text("s", "վ")).frame(maxWidth: .infinity) }.tint(.white)
                }
                Button(intent: SkipRestIntent()) { Text(state.text("Skip", "Բաց թողնել")).frame(maxWidth: .infinity) }.tint(.white)
            }
        }
        .font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.7).buttonStyle(.bordered)
    }
}
