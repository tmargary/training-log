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
            WorkoutActivityLockScreen(state: context.state, isStale: context.isStale)
                .activityBackgroundTint(.black.opacity(0.75))
                .activitySystemActionForegroundColor(.mint)
                .widgetURL(WorkoutLink.workout)
        } dynamicIsland: { context in
            let state = context.state
            let counting = !context.isStale && state.isCounting(at: .now)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    ActivitySetProgress(state: state).padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if counting { ActivityCountdown(state: state).font(.title2.bold()).frame(maxWidth: 80, alignment: .trailing).padding(.trailing, 4) }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 10) {
                        ActivityNextSet(state: state)
                        ActivityButtons(state: state, isCounting: counting)
                    }.padding(.horizontal, 4)
                }
            } compactLeading: {
                Image(systemName: counting ? "timer" : "dumbbell.fill").foregroundStyle(.mint)
            } compactTrailing: {
                if counting { ActivityCountdown(state: state).frame(maxWidth: 44).foregroundStyle(.mint) }
                else { Text("\(state.loggedSets)/\(state.totalSets)").rollingDigits().foregroundStyle(.mint) }
            } minimal: {
                if counting { ActivityCountdown(state: state).font(.caption2).foregroundStyle(.mint) }
                else { Image(systemName: "dumbbell.fill").foregroundStyle(.mint) }
            }
            .widgetURL(WorkoutLink.workout)
            .keylineTint(.mint)
        }
    }
}
