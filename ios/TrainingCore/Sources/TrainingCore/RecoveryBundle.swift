import Foundation

/// Reduces the web app's recovery bundle to one standard web backup.
///
/// A bundle holds up to four copies of the same data: the running app, the browser's storage now and at startup,
/// and the cloud. The most complete copy of each workout wins. For other records the running app wins,
/// then the browser, then the cloud.
struct RecoveryBundle {
    static let app = "w26-recovery"
    private static let collections = ["weights", "body", "inbody", "exercises"]

    /// A standard web backup, ready for the normal import.
    let backup: JSONValue
    /// Workouts whose copies differed, so one had to be chosen.
    let differingWorkouts: Int

    init(_ root: JSONValue, canContinueWorkout: Bool) throws {
        guard root["live"].object != nil else { throw DataError.invalid("live") }
        var copies = Copies()
        copies.add(live: root["live"])
        copies.add(browser: root["browser"])
        copies.add(browser: root["browserAtStartup"])
        copies.add(cloud: root["cloud"])
        copies.dropDeleted()
        var workouts = copies.workouts.compactMapValues { $0.max { Self.completeness($0) < Self.completeness($1) } }
        differingWorkouts = copies.workouts.values.count { versions in
            versions.dropFirst().contains { Self.content($0) != Self.content(versions[0]) }
        }
        Self.closeUnfinished(&workouts, canContinueWorkout: canContinueWorkout)

        var fields: [String: JSONValue] = ["app": .string("w26"), "version": .number(1), "sessions": .object(workouts)]
        fields["settings"] = copies.settings
        for name in Self.collections { fields[name] = .object(copies.records[name] ?? [:]) }
        backup = .object(fields)
    }

    /// Finished beats unfinished, then more logged sets, then later activity.
    private static func completeness(_ workout: JSONValue) -> (Int, Int, Double) {
        (workout["status"].string == "done" ? 1 : 0, loggedSets(workout), lastActivity(workout))
    }

    private static func loggedSets(_ workout: JSONValue) -> Int {
        (workout["exercises"].array ?? []).flatMap { $0["sets"].array ?? [] }.count { set in set["done"].bool == true }
    }

    private static func lastActivity(_ workout: JSONValue) -> Double {
        ["lastAt", "finishedAt", "startedAt"].compactMap { workout[$0].number }.max() ?? 0
    }

    private static func date(_ value: JSONValue) -> Date? {
        if let milliseconds = value.number { return Date(timeIntervalSince1970: milliseconds / 1000) }
        return value.string.flatMap { (try? Date($0, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))) ?? (try? Date($0, strategy: .iso8601)) }
    }

    /// Everything the user would notice. Save bookkeeping such as tokens is left out.
    private static func content(_ workout: JSONValue) -> [String: JSONValue] {
        (workout.object ?? [:]).filter { ["status", "note", "exercises", "date"].contains($0.key) }
    }

    /// The app allows one unfinished workout. The latest may continue; older ones finish at their last activity, or go if empty.
    private static func closeUnfinished(_ workouts: inout [String: JSONValue], canContinueWorkout: Bool) {
        let unfinished = workouts.filter { $0.value["status"].string == "active" }
            .sorted { (lastActivity($0.value), $0.key) > (lastActivity($1.value), $1.key) }
        for (id, workout) in unfinished.dropFirst(canContinueWorkout ? 1 : 0) {
            guard loggedSets(workout) > 0, var fields = workout.object else { workouts[id] = nil; continue }
            fields["status"] = .string("done")
            if lastActivity(workout) > 0 { fields["finishedAt"] = .numeric(lastActivity(workout)) }
            workouts[id] = .object(fields)
        }
    }

    /// Every copy found in the bundle, in order of trust.
    private struct Copies {
        private(set) var workouts: [String: [JSONValue]] = [:]
        private(set) var records: [String: [String: JSONValue]] = [:]
        private(set) var settings: JSONValue?
        /// Workouts deleted in the cloud, with the time of deletion.
        private var deletions: [String: Date] = [:]

        mutating func add(live: JSONValue) {
            add(settings: live["settings"])
            add(collections: live["collections"])
            add(workout: live["draft"])
            add(workout: live["remoteDraft"])
            for receipt in live["completionBackups"].array ?? [] { add(workout: receipt["workout"]) }
            for change in (live["sync"]["pending"].object ?? [:]).values { add(pending: change) }
        }

        mutating func add(browser: JSONValue) {
            for (key, value) in (browser["entries"].object ?? [:]).sorted(by: { $0.key < $1.key }) {
                if key == "w26.cache.v1" { add(settings: value["settings"]); add(collections: value) }
                else if key == "w26.draft.v1" { add(workout: value) }
                else if key == "w26.pend.v2" { for change in (value.object ?? [:]).values { add(pending: change) } }
                else if key.hasPrefix("w26.workout-outbox.v1.") { add(pending: value) }
                else if key.hasPrefix("w26.completion.v1.") || key.hasPrefix("w26.workout-backup.v1.") { add(workout: value["workout"]) }
            }
        }

        mutating func add(cloud: JSONValue) {
            for record in cloud["records"].array ?? [] {
                guard let path = record["path"].string else { continue }
                let parts = path.split(separator: "/").map(String.init)
                if path == "settings" { add(settings: record["data"]) }
                guard parts.count == 3, parts[0] == "log" else { continue }
                if let date = RecoveryBundle.date(record["deletedAt"]) { deletions[parts[2]] = date }
                if parts[1] == "sessions" { add(workout: record["data"]) }
                else { add(record["data"], id: parts[2], to: parts[1]) }
            }
        }

        /// Old copies in the browser must not bring back a workout deleted later in the cloud.
        mutating func dropDeleted() {
            for (id, date) in deletions {
                workouts[id]?.removeAll { RecoveryBundle.lastActivity($0) <= date.timeIntervalSince1970 * 1000 }
                if workouts[id]?.isEmpty == true { workouts[id] = nil }
            }
        }

        private mutating func add(settings value: JSONValue) {
            if settings == nil, value.object != nil { settings = value }
        }

        private mutating func add(collections value: JSONValue) {
            for workout in (value["sessions"].object ?? [:]).values { add(workout: workout) }
            for name in RecoveryBundle.collections {
                for (id, record) in value[name].object ?? [:] { add(record, id: id, to: name) }
            }
        }

        private mutating func add(pending change: JSONValue) {
            guard let collection = change["c"].string, let id = change["id"].string else { return }
            if collection == "sessions" { add(workout: change["data"]) } else { add(change["data"], id: id, to: collection) }
        }

        private mutating func add(workout: JSONValue) {
            guard let id = workout["id"].string, !id.isEmpty, workout["exercises"].array != nil else { return }
            workouts[id, default: []].append(workout)
        }

        private mutating func add(_ record: JSONValue, id: String, to collection: String) {
            guard RecoveryBundle.collections.contains(collection), record.object != nil, records[collection]?[id] == nil else { return }
            records[collection, default: [:]][id] = record
        }
    }
}
