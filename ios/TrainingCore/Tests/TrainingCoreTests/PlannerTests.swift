import XCTest
@testable import TrainingCore

final class PlannerTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1796126400)
    func testRoutineIdentitySurvivesPersistenceAndWebExport() throws {
        let workout = WorkoutSession(startedAt: now, routineID: "A")
        let encoded = try JSONEncoder().encode(workout)
        XCTAssertEqual(try JSONDecoder().decode(WorkoutSession.self, from: encoded).routineID, "A")
        var legacy = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        legacy.removeValue(forKey: "routineID")
        XCTAssertNil(try JSONDecoder().decode(WorkoutSession.self, from: JSONSerialization.data(withJSONObject: legacy)).routineID)
        let web = try BackupService().exportWeb(TrainingData(workouts: [workout]))
        let exported = try JSONDecoder().decode(JSONValue.self, from: web)
        XCTAssertEqual(exported["sessions"][workout.id.uuidString]["day"], .string("A"))
    }
    func testRoutineLibraryRequiresProfileAndUsesSharedPrescriptions() throws {
        let provider = SharedWorkoutRoutines()
        XCTAssertTrue(try provider.routines(data: TrainingData(), now: now).isEmpty)
        let data = TrainingData(collections: ["settings": .object(["nativeProfile": .object([
            "equipment": .string("gym"), "days": .string("3"), "start": .string("2026-12-01")
        ])])])
        let routines = try provider.routines(data: data, now: now)
        XCTAssertTrue(Set(["A", "B", "C"]).isSubset(of: Set(routines.map(\.id))))
        XCTAssertEqual(Set(routines.map(\.id)).count, routines.count)
        let first = try XCTUnwrap(routines.first { $0.id == "A" })
        XCTAssertFalse(first.en.isEmpty)
        XCTAssertNotEqual(first.en, first.hy)
        XCTAssertGreaterThan(first.plan.minutes, 0)
        XCTAssertFalse(first.plan.items.isEmpty)
        XCTAssertTrue(first.plan.items.allSatisfy { $0.sets >= 2 && $0.rest > 0 && $0.low <= $0.high })
        let deload = try provider.routines(data: data, now: now.addingTimeInterval(35 * 86400))
        let deloadFirst = try XCTUnwrap(deload.first { $0.id == "A" })
        XCTAssertLessThan(deloadFirst.plan.items.reduce(0) { $0 + $1.sets }, first.plan.items.reduce(0) { $0 + $1.sets })
        XCTAssertEqual(try provider.routines(data: data, now: now).map(\.id), routines.map(\.id))
    }
    func testNativeAdapterRunsBundledRulesAndHonorsTimeLimit() throws {
        let planner = SharedWorkoutPlanner()
        let first = try planner.plan(data: TrainingData(), checkIn: WorkoutCheckIn(minutes: 30), now: now)
        let repeatPlan = try planner.plan(data: TrainingData(), checkIn: WorkoutCheckIn(minutes: 30), now: now)
        XCTAssertFalse(first.items.isEmpty)
        XCTAssertLessThanOrEqual(first.minutes, 30)
        XCTAssertEqual(first.items.map(\.id), repeatPlan.items.map(\.id))
        XCTAssertThrowsError(try planner.plan(data: TrainingData(), checkIn: WorkoutCheckIn(minutes: 0), now: now))
    }
    func testBeginnerMovesAreOnlyForTrainingWithoutWeights() throws {
        let beginner: Set = ["wall_push", "chair_squat", "prone_w", "glute_bridge", "bw_calf", "push_up"]
        // Yesterday's heavy lifts are still resting: the easy versions must not take their place.
        let yesterday = Int(now.timeIntervalSince1970 * 1000) - 20 * 3_600_000
        let lifts = ["bench", "squat", "machine_row", "machine_press", "leg_press"].map { id in
            let set = #"{"done":true,"w":60,"r":8,"rir":1,"at":\#(yesterday)}"#
            return #"{"ex":"\#(id)","sets":[\#(set),\#(set),\#(set)]}"#
        }.joined(separator: ",")
        let backup = Data(#"{"app":"w26","version":1,"sessions":{"a":{"id":"a","date":"2026-11-30","status":"done","startedAt":\#(yesterday),"finishedAt":\#(yesterday),"exercises":[\#(lifts)]}}}"#.utf8)
        let gym = try BackupService().preview(backup, existing: TrainingData(), catalog: []).after
        for energy in ["normal", "high"] {
            var checkIn = WorkoutCheckIn(energy: energy)
            checkIn.pool = true
            let plan = try SharedWorkoutPlanner().plan(data: gym, checkIn: checkIn, now: now)
            XCTAssertFalse(plan.items.isEmpty)
            let offered = Set(plan.items.map(\.id) + (plan.candidates ?? []).map(\.exercise.id))
            XCTAssertEqual(offered.intersection(energy == "high" ? beginner : beginner.subtracting(["push_up"])), [], energy)
        }
        let home = TrainingData(collections: ["settings": .object(["nativeProfile": .object(["equipment": .string("bodyweight only")])])])
        let plan = try SharedWorkoutPlanner().plan(data: home, checkIn: WorkoutCheckIn(energy: "high"), now: now)
        XCTAssertFalse(beginner.isDisjoint(with: plan.items.map(\.id)), "\(plan.items.map(\.id))")
    }
    func testRemovingExercisesShortensThePlan() throws {
        let plan = try SharedWorkoutPlanner().plan(data: TrainingData(), checkIn: WorkoutCheckIn(), now: now)
        let left = plan.removing([try XCTUnwrap(plan.items.first).id])
        XCTAssertEqual(left.items, Array(plan.items.dropFirst()))
        XCTAssertLessThan(left.minutes, plan.minutes)
        XCTAssertEqual(plan.removing(["unknown"]).minutes, plan.minutes)
        XCTAssertEqual(plan.removing(Set(plan.items.map(\.id))).minutes, 0)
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

    func testLowerBackBelowTheGoalIsNeverLeftOutForEquipment() throws {
        // Everything but the lower back and the adductors was trained three times this week, without RIR.
        let lifts = ["bench", "seated_row", "lat_pd", "leg_press", "leg_curl", "calf", "ab_crunch_machine", "db_shrug", "hammer_curl", "pushdown", "machine_ohp", "hip_thrust"]
        let sessions = [6, 5, 4].map { day -> String in
            let at = Int(now.timeIntervalSince1970 * 1000) - day * 86_400_000
            let exercises = lifts.map { #"{"ex":"\#($0)","sets":[{"done":true,"w":20,"r":10,"at":\#(at)}]}"# }.joined(separator: ",")
            return #""s\#(day)":{"id":"s\#(day)","date":"2026-11-\#(30 - day + 1)","status":"done","startedAt":\#(at),"finishedAt":\#(at),"exercises":[\#(exercises)]}"#
        }.joined(separator: ",")
        let backup = Data(#"{"app":"w26","version":1,"settings":{"nativeProfile":{"equipment":"gym","days":"3","start":"2026-11-20","priorities":"chest, calves, glutes"}},"sessions":{\#(sessions)}}"#.utf8)
        let data = try BackupService().preview(backup, existing: TrainingData(), catalog: []).after
        for minutes in [30, 60] {
            let plan = try SharedWorkoutPlanner().plan(data: data, checkIn: WorkoutCheckIn(minutes: minutes), now: now)
            XCTAssertLessThan(try XCTUnwrap(plan.credits["lowerBack"]), 2)
            XCTAssertTrue(plan.items.contains { $0.id == "back_ext" }, "\(plan.items.map(\.id))")
            XCTAssertFalse(plan.deferred.contains { $0.id == "lowerBack" })
            XCTAssertLessThanOrEqual(plan.minutes, minutes)
        }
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
