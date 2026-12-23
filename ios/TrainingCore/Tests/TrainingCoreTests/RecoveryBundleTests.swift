import Foundation
import Testing
@testable import TrainingCore

struct RecoveryBundleTests {
    private let catalog = [ExerciseDefinition(id: "bench", en: "Bench", hy: "Մամլում", unit: .reps)]

    private func workout(_ id: String, status: String = "done", sets: Int, lastAt: Int = 1_796_130_000_000, note: String = "") -> String {
        let rows = Array(repeating: #"{"done":true,"w":50,"r":8}"#, count: sets).joined(separator: ",")
        return #"{"id":"\#(id)","date":"2026-12-01","status":"\#(status)","startedAt":1796126400000,"lastAt":\#(lastAt),"note":"\#(note)","exercises":[{"ex":"bench","sets":[\#(rows)]}]}"#
    }

    private func bundle(live: String = "", draft: String = "null", entries: String = "", cloud: String = "") -> Data {
        Data(#"{"app":"w26-recovery","version":1,"live":{"settings":{"heightCm":180},"collections":{"sessions":{\#(live)},"weights":{"2026-12-01":{"date":"2026-12-01","kg":75}}},"draft":\#(draft),"remoteDraft":null,"completionBackups":[],"sync":{"pending":{}}},"browser":{"entries":{\#(entries)}},"browserAtStartup":null,"cloud":{"status":"complete","records":[\#(cloud)]}}"#.utf8)
    }

    private func plan(_ bytes: Data, existing: TrainingData = TrainingData()) throws -> ImportPlan {
        try BackupService().preview(bytes, existing: existing, catalog: catalog)
    }

    @Test func `collects workouts from every copy`() throws {
        let result = try plan(bundle(
            live: #""a":\#(workout("a", sets: 1))"#,
            entries: #""w26.completion.v1.b":{"workout":\#(workout("b", sets: 2))},"w26.workout-outbox.v1.c":{"c":"sessions","id":"c","data":\#(workout("c", sets: 1))}"#,
            cloud: #"{"path":"log/sessions/d","data":\#(workout("d", sets: 1))},{"path":"log/weights/2026-12-02","data":{"date":"2026-12-02","kg":74}},{"path":"log/weights/2026-12-01","data":{"date":"2026-12-01","kg":99}}"#))
        #expect(result.addedWorkouts == 4)
        #expect(result.differingWorkouts == 0)
        #expect(result.after.records("weights").count == 2)
        #expect(result.after.records("weights")["2026-12-01"]?["kg"].number == 75, "The running app's record wins")
        #expect(result.after.records("settings")["heightCm"]?.number == 180)
    }

    @Test func `chooses finished, then fuller, then later copies`() throws {
        let result = try plan(bundle(
            live: #""a":\#(workout("a", status: "active", sets: 3)),"b":\#(workout("b", sets: 1)),"c":\#(workout("c", sets: 1, note: "old"))"#,
            cloud: #"{"path":"log/sessions/a","data":\#(workout("a", sets: 2))},{"path":"log/sessions/b","data":\#(workout("b", sets: 4))},{"path":"log/sessions/c","data":\#(workout("c", sets: 1, lastAt: 1_796_130_500_000, note: "new"))}"#))
        let byID = Dictionary(uniqueKeysWithValues: result.after.workouts.map { ($0.webRecord?["id"].string ?? "", $0) })
        #expect(byID["a"]?.status == .completed)
        #expect(byID["b"]?.loggedSets == 4)
        #expect(byID["c"]?.note == "new" || byID["c"]?.webRecord?["note"].string == "new")
        #expect(result.differingWorkouts == 3)
    }

    @Test func `does not bring back deleted workouts`() throws {
        let deleted = #"{"path":"log/sessions/a","data":null,"deletedAt":"2027-01-05T10:00:00.000Z"}"#
        let result = try plan(bundle(entries: #""w26.cache.v1":{"sessions":{"a":\#(workout("a", sets: 1))}}"#, cloud: deleted))
        #expect(result.addedWorkouts == 0)
    }

    @Test func `keeps one unfinished workout`() throws {
        let copies = #""a":\#(workout("a", status: "active", sets: 1, lastAt: 1_796_127_000_000)),"b":\#(workout("b", status: "active", sets: 0, lastAt: 1_796_126_500_000)),"c":\#(workout("c", status: "active", sets: 2))"#
        let result = try plan(bundle(live: copies))
        #expect(result.after.workouts.count == 2)
        #expect(result.after.workouts.filter { $0.status == .active }.map(\.loggedSets) == [2])
        let busy = try plan(bundle(live: copies), existing: TrainingData(workouts: [WorkoutSession()]))
        #expect(busy.after.workouts.filter { $0.status == .active }.count == 1)
        #expect(busy.addedWorkouts == 2)
    }

    @Test func `keeps what is already on this device`() throws {
        let first = try plan(bundle(live: #""a":\#(workout("a", sets: 1))"#)).after
        let result = try plan(bundle(live: #""a":\#(workout("a", sets: 3)),"b":\#(workout("b", sets: 1))"#), existing: first)
        #expect(result.keptRecords == 1)
        #expect(result.addedWorkouts == 1)
        #expect(result.after.workouts.first { $0.webRecord?["id"].string == "a" }?.loggedSets == 1)
    }

    @Test func `keeps unclear sets with their original note`() throws {
        let unclear = #"{"id":"n","date":"2026-12-01","status":"done","startedAt":1796126400000,"exercises":[{"ex":"bench","sets":[{"done":true,"w":"20","r":"","source":{"Original entry":"5–6x20kg"}},{"done":true,"w":20,"r":8}]}]}"#
        let result = try plan(bundle(live: #""n":\#(unclear)"#))
        #expect(result.setsNeedingReview == 1)
        var workout = try #require(result.after.workouts.first)
        let set = workout.exercises[0].sets[0]
        #expect(set.needsReview)
        #expect(set.originalEntry == "5–6x20kg")
        #expect(WorkoutLogging().volume(workout) == 160)
        #expect(try plan(BackupService().export(result.after)).after == result.after)
        try workout.editSet(exerciseID: workout.exercises[0].id, setID: set.id, weightKg: 20, amount: 6, rir: nil)
        #expect(!workout.exercises[0].sets[0].needsReview)
    }

    @Test func `rejects a bundle without data`() {
        #expect(throws: DataError.self) { try plan(Data(#"{"app":"w26-recovery","version":1}"#.utf8)) }
    }
}
