import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct TrainingLogWidgets: WidgetBundle {
    var body: some Widget { WorkoutActivityWidget() }
}

struct WorkoutActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            LockScreenView(state: context.state, isStale: context.isStale)
                .padding(16)
                .activityBackgroundTint(.black.opacity(0.75))
                .activitySystemActionForegroundColor(.mint)
                .widgetURL(WorkoutLink.workout)
        } dynamicIsland: { context in
            let state = context.state
            let counting = !context.isStale && state.isCounting(at: .now)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    SetProgress(state: state).padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if counting { Countdown(state: state).font(.title2.bold()).frame(maxWidth: 80, alignment: .trailing).padding(.trailing, 4) }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 10) {
                        NextSet(state: state)
                        ActivityButtons(state: state, isCounting: counting)
                    }.padding(.horizontal, 4)
                }
            } compactLeading: {
                Image(systemName: counting ? "timer" : "dumbbell.fill").foregroundStyle(.mint)
            } compactTrailing: {
                if counting { Countdown(state: state).frame(maxWidth: 44).foregroundStyle(.mint) }
                else { Text("\(state.loggedSets)/\(state.totalSets)").rollingDigits().foregroundStyle(.mint) }
            } minimal: {
                if counting { Countdown(state: state).font(.caption2).foregroundStyle(.mint) }
                else { Image(systemName: "dumbbell.fill").foregroundStyle(.mint) }
            }
            .widgetURL(WorkoutLink.workout)
            .keylineTint(.mint)
        }
    }
}

private struct RollingDigits: ViewModifier {
    let countsDown: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.monospacedDigit().contentTransition(reduceMotion ? .identity : .numericText(countsDown: countsDown))
    }
}

private extension View {
    /// Rolls digits when they change, like `rollingNumber` in the app. The system times it.
    func rollingDigits(countsDown: Bool = false) -> some View { modifier(RollingDigits(countsDown: countsDown)) }
}

private struct LockScreenView: View {
    let state: WorkoutActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        let counting = !isStale && state.isCounting(at: .now)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SetProgress(state: state)
                Spacer()
                if counting { Countdown(state: state).font(.title.bold()).frame(maxWidth: 110, alignment: .trailing) }
                else if state.restEnd != nil {
                    Label(state.isHold ? state.text("Hold finished", "Պահումն ավարտված է") : state.text("Rest finished", "Հանգիստն ավարտված է"), systemImage: "checkmark.circle.fill")
                        .font(.subheadline.bold()).foregroundStyle(.mint)
                }
            }
            if counting, let start = state.restStart, let end = state.restEnd, start < end {
                ProgressView(timerInterval: start...end, countsDown: true) { EmptyView() } currentValueLabel: { EmptyView() }.tint(.mint)
            }
            NextSet(state: state)
            ActivityButtons(state: state, isCounting: counting)
        }
        .foregroundStyle(.white)
    }
}

private struct SetProgress: View {
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        Label("\(state.loggedSets)/\(state.totalSets) \(state.text("sets", "մոտեցում"))", systemImage: "dumbbell.fill")
            .font(.subheadline.bold()).rollingDigits().foregroundStyle(.mint)
    }
}

private struct Countdown: View {
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        if let end = state.restEnd {
            Text(timerInterval: min(Date.now, end)...end, countsDown: true).rollingDigits(countsDown: true).multilineTextAlignment(.trailing)
        }
    }
}

private struct NextSet: View {
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(state.exercise ?? state.text("All sets logged", "Բոլոր մոտեցումները գրանցված են")).font(.headline).lineLimit(1)
            if let detail = state.detail { Text(detail).font(.subheadline).rollingDigits().foregroundStyle(.white.opacity(0.75)).lineLimit(1) }
        }
    }
}

private struct ActivityButtons: View {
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
