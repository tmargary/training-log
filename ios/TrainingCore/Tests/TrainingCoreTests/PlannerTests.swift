import XCTest
@testable import TrainingCore

final class PlannerTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1796126400)
    func testNativeAdapterRunsBundledRulesAndHonorsTimeLimit() throws {
        let planner = SharedWorkoutPlanner()
        let first = try planner.plan(data: TrainingData(), checkIn: WorkoutCheckIn(minutes: 30), now: now)
        let repeatPlan = try planner.plan(data: TrainingData(), checkIn: WorkoutCheckIn(minutes: 30), now: now)
        XCTAssertFalse(first.items.isEmpty)
        XCTAssertLessThanOrEqual(first.minutes, 30)
        XCTAssertEqual(first.items.map(\.id), repeatPlan.items.map(\.id))
        XCTAssertThrowsError(try planner.plan(data: TrainingData(), checkIn: WorkoutCheckIn(minutes: 0), now: now))
    }
    func testCoverageUsesPrimaryAndSecondaryCreditAndExcludesWarmup() throws {
        let backup = Data(#"{"app":"w26","version":1,"sessions":{"a":{"id":"a","date":"2026-12-01","status":"done","startedAt":1796126300000,"finishedAt":1796126350000,"exercises":[{"ex":"bench","sets":[{"done":true,"w":30,"r":8,"at":1796126330000,"rir":2},{"done":true,"w":20,"r":8,"at":1796126330000,"warmup":true}]}]}}}"#.utf8)
        let data = try BackupService().preview(backup, existing: TrainingData(), catalog: []).after
        let plan = try SharedWorkoutPlanner().plan(data: data, checkIn: WorkoutCheckIn(), now: now)
        XCTAssertEqual(plan.credits["chest"], 1)
        XCTAssertEqual(plan.credits["triceps"], 0.5)
        XCTAssertFalse(plan.items.contains { $0.id == "bench" })
    }
    func testEquipmentProfileLimitsCandidates() throws {
        let data = TrainingData(collections: ["settings": .object(["nativeProfile": .object(["equipment": .string("bodyweight only"), "days": .string("2"), "start": .string("2026-12-01")])])])
        let plan = try SharedWorkoutPlanner().plan(data: data, checkIn: WorkoutCheckIn(), now: now)
        let allowed = Set("wall_push push_up prone_w chair_squat glute_bridge bw_calf dead_bug hyper_bw plank side_plank hollow_hold heel_dig_bridge side_lying_adduction prone_back_extension".split(separator: " ").map(String.init))
        XCTAssertFalse(plan.items.isEmpty)
        XCTAssertTrue(plan.items.allSatisfy { allowed.contains($0.id) })
    }

    func testPrescriptionsSurviveSessionPersistenceWithoutMarkingSetsLogged() throws {
        let plan = try SharedWorkoutPlanner().plan(data: TrainingData(), checkIn: WorkoutCheckIn(), now: now)
        let item = try XCTUnwrap(plan.items.first)
        var workout = WorkoutSession(startedAt: now)
        let definition = ExerciseDefinition(id: item.id, en: item.id, hy: item.id, unit: .reps)
        try workout.addExercise(definition, prescription: item)
        for _ in 1..<item.sets { try workout.addSet(to: workout.exercises[0].id) }
        let restored = try JSONDecoder().decode(WorkoutSession.self, from: JSONEncoder().encode(workout))
        XCTAssertEqual(restored.exercises[0].prescription, item)
        XCTAssertEqual(restored.totalSets, item.sets)
        XCTAssertEqual(restored.loggedSets, 0)
    }
}
