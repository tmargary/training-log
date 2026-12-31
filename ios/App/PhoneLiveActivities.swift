import ActivityKit
import Foundation

/// The iPhone's own Live Activities. Decides nothing, because only a real phone can test it.
@MainActor
final class PhoneLiveActivities: LiveActivitySystem {
    private typealias WorkoutActivity = Activity<WorkoutActivityAttributes>
    /// Kept because the system soon leaves an activity that is gone out of its list.
    private var started: WorkoutActivity?

    var isAllowed: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }

    func presence(of workoutID: UUID) -> LiveActivityPresence? {
        let id = workoutID.uuidString
        if WorkoutActivity.activities.contains(where: { $0.attributes.workoutID == id && Self.isAlive($0) }) { return .alive }
        return started?.attributes.workoutID == id && started?.activityState == .dismissed ? .gone : nil
    }

    func start(_ snapshot: LiveActivityController.Snapshot) throws {
        // An ended one can stay on the Lock Screen for hours, next to the new one.
        let ended = WorkoutActivity.activities.filter { !Self.isAlive($0) }.map(\.id)
        if !ended.isEmpty { Task { await Self.remove(ended) } }
        started = try WorkoutActivity.request(attributes: WorkoutActivityAttributes(workoutID: snapshot.workoutID.uuidString, startedAt: snapshot.startedAt),
                                              content: Self.content(snapshot.state))
    }

    func update(_ snapshot: LiveActivityController.Snapshot) async -> Bool {
        let id = snapshot.workoutID.uuidString
        guard await Self.update(id, with: snapshot.state) else { return false }
        // After a restart of the app, the activity of the earlier process is taken over.
        if started?.attributes.workoutID != id { started = WorkoutActivity.activities.first { $0.attributes.workoutID == id } }
        return true
    }

    func endAll(except workoutID: UUID?) async { await Self.end(except: workoutID?.uuidString) }

    /// The system redraws the activity at the stale date, which is how it notices that the rest is over.
    private nonisolated static func content(_ state: WorkoutActivityAttributes.ContentState) -> ActivityContent<WorkoutActivityAttributes.ContentState> {
        ActivityContent(state: state, staleDate: state.restEnd)
    }

    private nonisolated static func isAlive(_ activity: Activity<WorkoutActivityAttributes>) -> Bool { [.active, .stale].contains(activity.activityState) }

    private nonisolated static func end(except workoutID: String?) async {
        for activity in Activity<WorkoutActivityAttributes>.activities where activity.attributes.workoutID != workoutID {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    private nonisolated static func remove(_ ids: [String]) async {
        for activity in Activity<WorkoutActivityAttributes>.activities where ids.contains(activity.id) { await activity.end(nil, dismissalPolicy: .immediate) }
    }

    private nonisolated static func update(_ workoutID: String, with state: WorkoutActivityAttributes.ContentState) async -> Bool {
        for activity in Activity<WorkoutActivityAttributes>.activities where activity.attributes.workoutID == workoutID && isAlive(activity) {
            await activity.update(content(state))
            return true
        }
        return false
    }
}
