import ActivityKit
import Foundation
import os

/// Keeps one Live Activity in step with the current workout.
@MainActor
final class LiveActivityController {
    struct Snapshot: Equatable {
        let workoutID: UUID
        let startedAt: Date
        let state: WorkoutActivityAttributes.ContentState
    }

    private typealias WorkoutActivity = Activity<WorkoutActivityAttributes>
    private let logger = Logger(subsystem: "com.tigran.traininglog", category: "LiveActivity")
    private var pending: Task<Void, Never>?
    private var shown: Snapshot?
    /// Set when the user removes the activity, so it does not come back for the same workout.
    private var startedWorkoutID: UUID?

    /// Shows the snapshot, or removes the activity when it is nil. Changes apply in the order they are requested.
    func show(_ snapshot: Snapshot?) async {
        let previous = pending
        let task = Task {
            await previous?.value
            await apply(snapshot)
        }
        pending = task
        await task.value
    }

    private func apply(_ snapshot: Snapshot?) async {
        guard snapshot != shown || snapshot == nil else { return }
        await Self.endAll(except: snapshot?.workoutID.uuidString)
        shown = snapshot
        guard let snapshot else { startedWorkoutID = nil; return }
        // The system redraws the activity at the stale date, which is how it notices that the rest is over.
        let content = ActivityContent(state: snapshot.state, staleDate: snapshot.state.restEnd)
        if await Self.update(snapshot.workoutID.uuidString, with: content) {
            startedWorkoutID = snapshot.workoutID
        } else if startedWorkoutID != snapshot.workoutID, ActivityAuthorizationInfo().areActivitiesEnabled {
            do {
                _ = try WorkoutActivity.request(attributes: WorkoutActivityAttributes(workoutID: snapshot.workoutID.uuidString, startedAt: snapshot.startedAt), content: content)
                startedWorkoutID = snapshot.workoutID
            } catch {
                // Starting is allowed only in the foreground. The next change after opening the app tries again.
                shown = nil
                logger.error("Could not start: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    private nonisolated static func endAll(except workoutID: String?) async {
        for activity in Activity<WorkoutActivityAttributes>.activities where activity.attributes.workoutID != workoutID {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    /// Returns false when no activity shows this workout, for example after the phone restarted.
    private nonisolated static func update(_ workoutID: String, with content: ActivityContent<WorkoutActivityAttributes.ContentState>) async -> Bool {
        for activity in Activity<WorkoutActivityAttributes>.activities where activity.attributes.workoutID == workoutID && [.active, .stale].contains(activity.activityState) {
            await activity.update(content)
            return true
        }
        return false
    }
}
