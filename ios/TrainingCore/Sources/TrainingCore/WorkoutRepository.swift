import Foundation

/// Local storage and any future sync adapter share stable workout IDs and revisions.
/// A cloud adapter must reconcile conflicts; it must never silently replace finished workouts.
@MainActor
public protocol WorkoutRepository {
    func load() throws -> [WorkoutSession]
    func save(_ session: WorkoutSession) throws
}

public enum WorkoutWritePolicy {
    public static func validate(_ candidate: WorkoutSession, against existing: [WorkoutSession]) throws {
        if let old = existing.first(where: { $0.id == candidate.id }) {
            if old == candidate { return }
            guard old.status == .active else { throw WorkoutError.finished }
            guard candidate.revision == old.revision + 1 else { throw WorkoutError.duplicateRecord }
        } else {
            guard candidate.status == .active, candidate.revision == 0 else { throw WorkoutError.duplicateRecord }
        }
        if candidate.status == .active && existing.contains(where: { $0.id != candidate.id && $0.status == .active }) {
            throw WorkoutError.activeWorkoutExists
        }
    }
}
