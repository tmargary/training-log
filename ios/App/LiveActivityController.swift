import Foundation
import Observation
import os

/// What the app needs from the system that draws Live Activities. Tests put a phone in its place that refuses, ends or loses them.
@MainActor
protocol LiveActivitySystem: AnyObject {
    /// Whether the iPhone's settings let this app show any.
    var isAllowed: Bool { get }
    /// Nil when the system knows none for this workout. One that ended can stay known as gone for a while.
    func presence(of workoutID: UUID) -> LiveActivityPresence?
    func start(_ snapshot: LiveActivityController.Snapshot) throws
    /// Returns false when no activity shows this workout, for example after the phone restarted.
    func update(_ snapshot: LiveActivityController.Snapshot) async -> Bool
    func endAll(except workoutID: UUID?) async
}

/// The system calls an activity `gone` whoever took it away: the user, the app or the system itself.
enum LiveActivityPresence { case alive, gone }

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

    private(set) var status = Status.idle
    private let system: any LiveActivitySystem
    private let logger = Logger(subsystem: "com.tigran.traininglog", category: "LiveActivity")
    @ObservationIgnored private var pending: Task<Void, Never>?
    /// What the running activity shows. Nil when there is none, so the next change or opening the app starts one.
    @ObservationIgnored private var shown: Snapshot?
    /// The workout whose activity the user swiped away. It does not come back by itself.
    @ObservationIgnored private var removedWorkoutID: UUID?

    /// When the shown activity began. After `systemLimit` the system takes it away by itself.
    @ObservationIgnored private var begun: Date?
    private static let systemLimit: TimeInterval = 8 * 3600
    private let now: () -> Date

    init(system: any LiveActivitySystem = PhoneLiveActivities(), now: @escaping () -> Date = { .now }) {
        self.system = system
        self.now = now
    }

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
    func forgetRemoval() { removedWorkoutID = nil }

    /// Looks at the iPhone's setting while no workout is running, when nothing else would notice it.
    func checkPermission() {
        guard status == .idle || status == .off else { return }
        status = system.isAllowed ? .idle : .off
    }

    private func apply(_ snapshot: Snapshot?) async {
        // The system can end an activity on its own, so an unchanged workout still needs one that is alive.
        if let snapshot, snapshot == shown, system.presence(of: snapshot.workoutID) == .alive { return }
        await system.endAll(except: snapshot?.workoutID)
        guard let snapshot else {
            shown = nil; status = .idle
            return forgetRemoval()
        }
        if await system.update(snapshot) {
            // One from before a restart of the app is at most as old as the workout.
            if shown?.workoutID != snapshot.workoutID { begun = snapshot.startedAt }
            shown = snapshot; status = .shown
            return
        }
        // Only the user takes away one that should still be there, unless the iPhone's settings did.
        // One that the app ended itself is not `shown` any more.
        if system.isAllowed, shown?.workoutID == snapshot.workoutID, system.presence(of: snapshot.workoutID) == .gone, let begun, now().timeIntervalSince(begun) < Self.systemLimit {
            removedWorkoutID = snapshot.workoutID
        }
        shown = nil
        guard removedWorkoutID != snapshot.workoutID else { status = .removed; return }
        guard system.isAllowed else { status = .off; return }
        do {
            try system.start(snapshot)
            begun = now()
            shown = snapshot; status = .shown
        } catch {
            // Starting is allowed only in the foreground. The next change or opening the app tries again.
            status = .failed(error.localizedDescription)
            logger.error("Could not start: \(error.localizedDescription, privacy: .public)")
        }
    }
}
