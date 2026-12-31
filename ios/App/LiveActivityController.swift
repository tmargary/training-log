import ActivityKit
import Foundation
import os

/// Keeps one Live Activity in step with the current workout.
@MainActor
@Observable
final class LiveActivityController {
    struct Snapshot: Equatable {
        let workoutID: UUID
        let startedAt: Date
        let state: WorkoutActivityAttributes.ContentState
    }

    /// What Settings can say about it. A phone that shows nothing gives no other sign.
    enum Status: Equatable {
        /// No workout, or turned off in the app.
        case idle
        /// The system accepted it.
        case shown
        /// Not allowed for this app in the iPhone's settings.
        case off
        /// The user swiped it away during this workout.
        case removed
        case failed(String)
    }

    private typealias WorkoutActivity = Activity<WorkoutActivityAttributes>
    private(set) var status = Status.idle
    private let logger = Logger(subsystem: "com.tigran.traininglog", category: "LiveActivity")
    @ObservationIgnored private var pending: Task<Void, Never>?
    /// What the running activity shows. Nil when there is none, so the next change or opening the app starts one.
    @ObservationIgnored private var shown: Snapshot?
    @ObservationIgnored private var started: WorkoutActivity?
    /// The workout whose activity the user swiped away. It does not come back by itself.
    @ObservationIgnored private var removedWorkoutID: UUID?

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

    /// Lets an activity that was swiped away come back with the next `show`.
    func forgetRemoval() { removedWorkoutID = nil; started = nil }

    /// Looks at the iPhone's setting while no workout is running, when nothing else would notice it.
    func checkPermission() {
        guard status == .idle || status == .off else { return }
        status = ActivityAuthorizationInfo().areActivitiesEnabled ? .idle : .off
    }

    private func apply(_ snapshot: Snapshot?) async {
        // The system can end an activity on its own, so an unchanged workout still needs one that is alive.
        if let snapshot, snapshot == shown, Self.isAlive(snapshot.workoutID.uuidString) { return }
        await Self.endAll(except: snapshot?.workoutID.uuidString)
        guard let snapshot else {
            shown = nil; started = nil; removedWorkoutID = nil; status = .idle
            return
        }
        let id = snapshot.workoutID.uuidString
        // The system redraws the activity at the stale date, which is how it notices that the rest is over.
        let content = ActivityContent(state: snapshot.state, staleDate: snapshot.state.restEnd)
        if await Self.update(id, with: content) {
            // After a restart of the app, the activity of the earlier process is taken over.
            if started?.attributes.workoutID != id { started = WorkoutActivity.activities.first { $0.attributes.workoutID == id } }
            shown = snapshot; status = .shown
            return
        }
        shown = nil
        if let started, started.attributes.workoutID == id, started.activityState == .dismissed { removedWorkoutID = snapshot.workoutID }
        guard removedWorkoutID != snapshot.workoutID else { status = .removed; return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { status = .off; return }
        do {
            started = try WorkoutActivity.request(attributes: WorkoutActivityAttributes(workoutID: id, startedAt: snapshot.startedAt), content: content)
            shown = snapshot; status = .shown
        } catch {
            // Starting is allowed only in the foreground. The next change or opening the app tries again.
            status = .failed(error.localizedDescription)
            logger.error("Could not start: \(error.localizedDescription, privacy: .public)")
        }
    }

    private static func isAlive(_ workoutID: String) -> Bool {
        WorkoutActivity.activities.contains { $0.attributes.workoutID == workoutID && [.active, .stale].contains($0.activityState) }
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
