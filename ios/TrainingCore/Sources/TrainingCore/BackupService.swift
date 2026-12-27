import Foundation

/// Decoding and merging never write storage. A repository commits a reviewed plan atomically.
public struct BackupService: Sendable {
    private struct NativeBackup: Codable {
        let app: String
        let version: Int
        let data: TrainingData
    }
    public init() {}
    public func export(_ data: TrainingData) throws -> Data {
        try data.validate()
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(NativeBackup(app: "training-log-native", version: 1, data: data))
    }
    public func preview(_ bytes: Data, existing: TrainingData, catalog: [ExerciseDefinition]) throws -> ImportPlan {
        guard bytes.count <= 50_000_000 else { throw DataError.invalid("file size (maximum 50 MB)") }
        let root = try JSONDecoder().decode(JSONValue.self, from: bytes)
        guard root["version"].number == 1 else { throw DataError.invalid("version") }
        var incoming: TrainingData
        var recovery: RecoveryBundle?
        switch root["app"].string {
        case "training-log-native": incoming = try JSONDecoder().decode(NativeBackup.self, from: bytes).data
        case "w26": incoming = try decodeWeb(root, bytes: bytes, catalog: catalog)
        case RecoveryBundle.app:
            let bundle = try RecoveryBundle(root, canContinueWorkout: existing.workouts.allSatisfy { $0.status != .active })
            recovery = bundle
            incoming = try decodeWeb(bundle.backup, bytes: bytes, catalog: catalog)
        default: throw DataError.invalid("app (use a web app backup, a recovery bundle or a native backup)")
        }
        let links = existing.storedLinks.merging(incoming.storedLinks) { here, _ in here }
        incoming.apply(links, catalog: catalog)
        if !incoming.storedLinks.isEmpty { incoming.storedLinks = [:] }
        try incoming.validate()
        var result = existing
        var added = 0, skipped = 0, records = 0, kept = 0, unclear = 0
        /// A standard backup stops at the first difference. Recovery fills gaps, so it keeps this device's version and goes on.
        func resolve(_ path: String) throws {
            guard recovery != nil else { throw DataError.conflict(path) }
            kept += 1
        }
        for session in incoming.workouts {
            if let old = result.workouts.first(where: {
                $0.id == session.id || (session.webRecord?["id"].string != nil && $0.webRecord?["id"].string == session.webRecord?["id"].string)
            }) {
                // A matching web source is a duplicate only while its projection is unchanged.
                let unchangedWeb = old.revision == 0 && session.revision == 0 && old.webRecord != nil && old.webRecord == session.webRecord
                if old == session || unchangedWeb { skipped += 1 }
                else { try resolve("sessions/" + (session.webRecord?["id"].string ?? session.id.uuidString)) }
            } else {
                result.workouts.append(session); added += 1
                unclear += session.exercises.flatMap(\.sets).count { $0.needsReview }
            }
        }
        for (name, value) in incoming.collections {
            if let values = value.object {
                var target = result.records(name)
                if let old = result.collections[name], old.object == nil { throw DataError.conflict(name) }
                for (id, record) in values {
                    if let old = target[id] {
                        if old != record { try resolve(name + "/" + id) }
                    } else { target[id] = record; records += 1 }
                }
                result.collections[name] = .object(target)
            } else if let old = result.collections[name] {
                guard old == value else { throw DataError.conflict(name) }
            } else { result.collections[name] = value; records += 1 }
        }
        for source in incoming.sourceFiles where !result.sourceFiles.contains(source) { result.sourceFiles.append(source) }
        if !links.isEmpty { result.storedLinks = links }
        try result.validate()
        return ImportPlan(before: existing, after: result, addedWorkouts: added, skippedWorkouts: skipped, addedRecords: records,
                          keptRecords: kept, differingWorkouts: recovery?.differingWorkouts ?? 0, setsNeedingReview: unclear)
    }

    /// A plan that replaces everything on this device with the file's contents.
    public func replacement(_ bytes: Data, existing: TrainingData, catalog: [ExerciseDefinition]) throws -> ImportPlan {
        let fresh = try preview(bytes, existing: TrainingData(), catalog: catalog)
        return ImportPlan(before: existing, after: fresh.after, addedWorkouts: fresh.addedWorkouts, skippedWorkouts: 0, addedRecords: fresh.addedRecords,
                          differingWorkouts: fresh.differingWorkouts, setsNeedingReview: fresh.setsNeedingReview, replacedWorkouts: existing.workouts.count)
    }

    private func decodeWeb(_ root: JSONValue, bytes: Data, catalog: [ExerciseDefinition]) throws -> TrainingData {
        guard let fields = root.object else { throw DataError.invalid("root") }
        for name in ["settings", "weights", "body", "inbody", "sleep", "exercises"] {
            if let value = fields[name], value.object == nil { throw DataError.invalid(name) }
        }
        var collections = fields
        for key in ["app", "version", "exportedAt", "sessions"] { collections.removeValue(forKey: key) }
        if let sessions = fields["sessions"], sessions.object == nil { throw DataError.invalid("sessions") }
        var workouts: [WorkoutSession] = []
        let definitions = Dictionary(uniqueKeysWithValues: catalog.map { ($0.id, $0) })
        for (id, raw) in root["sessions"].object ?? [:] {
            guard raw["id"].string == id, let rows = raw["exercises"].array,
                  let status = raw["status"].string, ["active", "done"].contains(status) else { throw DataError.invalid("sessions/" + id) }
            let started = try timestamp(raw["startedAt"], fallback: dateOnly(raw["date"].string), path: id + "/startedAt")
            let finish = status == "done" ? try timestamp(raw["finishedAt"], fallback: started, path: id + "/finishedAt") : nil
            let updated = try timestamp(raw["lastAt"], fallback: finish ?? started, path: id + "/lastAt")
            let exercises = try rows.map { row -> WorkoutExercise in
                guard let exerciseID = row["ex"].string, !exerciseID.isEmpty, let sets = row["sets"].array else { throw DataError.invalid(id + "/exercise") }
                let customName = root["exercises"][exerciseID]["name"].string
                let name = row["displayName"].string ?? customName ?? exerciseID
                let inferred: ExerciseUnit = sets.contains(where: { $0["seconds"].number != nil || $0["source"]["Duration sec"].number != nil }) ? .s : .reps
                let explicitUnit = row["unit"].string ?? root["exercises"][exerciseID]["unit"].string
                if let explicitUnit, ExerciseUnit(rawValue: explicitUnit) == nil { throw DataError.invalid(exerciseID + "/unit") }
                let unit = explicitUnit.flatMap(ExerciseUnit.init(rawValue:)) ?? definitions[exerciseID]?.unit ?? inferred
                let definition = ExerciseDefinition(id: exerciseID,
                    en: row["displayName"].string ?? customName ?? definitions[exerciseID]?.en ?? name,
                    hy: root["exercises"][exerciseID]["hy"].string ?? definitions[exerciseID]?.hy ?? name, unit: unit)
                return WorkoutExercise(definition: definition, sets: try sets.map { set in
                    guard set.object != nil else { throw DataError.invalid(id + "/set") }
                    let done = set["done"].bool ?? false
                    let amount = definition.unit == .s
                        ? (try optionalNumber(set["seconds"], path: "seconds") ?? optionalNumber(set["source"]["Duration sec"], path: "Duration sec") ?? optionalNumber(set["r"], path: "r"))
                        : try optionalNumber(set["r"], path: "r")
                    let weight = try optionalNumber(set["w"], path: "w")
                    let effort = try optionalNumber(set["rir"], path: "rir")
                    guard effort == nil || (effort! >= 0 && effort! <= 100 && effort!.rounded() == effort!) else { throw DataError.invalid("rir") }
                    let at = done ? try timestamp(set["at"], fallback: updated, path: id + "/set timestamp") : nil
                    return WorkoutSet(weight: weight, amount: amount, rir: effort.map(Int.init), loggedAt: at, webRecord: set)
                }, webRecord: row)
            }
            workouts.append(WorkoutSession(startedAt: started, finishedAt: finish, updatedAt: updated, exercises: exercises, webRecord: raw))
        }
        return TrainingData(workouts: workouts, collections: collections, sourceFiles: [bytes])
    }

    public func exportWeb(_ data: TrainingData) throws -> Data {
        try data.validate()
        var root = data.collections
        root["app"] = .string("w26"); root["version"] = .number(1)
        root["exportedAt"] = .string(ISO8601DateFormatter().string(from: Date()))
        var records: [String: JSONValue] = [:]
        for workout in data.workouts {
            let id = workout.webRecord?["id"].string ?? workout.id.uuidString
            if workout.revision == 0, let raw = workout.webRecord { records[id] = raw; continue }
            var raw = workout.webRecord?.object ?? [:]
            raw["id"] = .string(id); raw["status"] = .string(workout.status == .active ? "active" : "done")
            if let day = workout.routineID { raw["day"] = .string(day) }
            raw["date"] = raw["date"] ?? .string(MetricService.day(workout.startedAt))
            raw["startedAt"] = raw["startedAt"] ?? .numeric(workout.startedAt.timeIntervalSince1970 * 1000)
            raw["lastAt"] = .numeric(workout.updatedAt.timeIntervalSince1970 * 1000)
            if let note = workout.note { raw["note"] = .string(note) }
            if let end = workout.finishedAt { raw["finishedAt"] = raw["finishedAt"] ?? .numeric(end.timeIntervalSince1970 * 1000) }
            raw["exercises"] = .array(workout.exercises.map { exercise in
                var row = exercise.webRecord?.object ?? [:]
                row["ex"] = .string(exercise.definition.id)
                row["displayName"] = .string(exercise.definition.en)
                row["unit"] = .string(exercise.definition.unit.rawValue)
                row["g"] = exercise.groupID.map(JSONValue.string)
                if let note = exercise.note { row["sessionNote"] = .string(note) }
                // The progression rules judge a set against what its plan asked for.
                if let target = exercise.prescription?.rir { row["targetRir"] = .number(Decimal(target)) }
                row["sets"] = .array(exercise.sets.map { set in
                    var record = set.webRecord?.object ?? [:]
                    record["done"] = .bool(set.isLogged)
                    record["w"] = set.weightKg.map(JSONValue.numeric) ?? .null
                    record[exercise.definition.unit == .s ? "seconds" : "r"] = set.amount.map(JSONValue.numeric) ?? .null
                    record["rir"] = set.rir.map { .number(Decimal($0)) } ?? .null
                    if let at = set.loggedAt { record["at"] = record["at"] ?? .numeric(at.timeIntervalSince1970 * 1000) }
                    return .object(record)
                })
                return .object(row)
            })
            records[id] = .object(raw)
        }
        root["sessions"] = .object(records)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(JSONValue.object(root))
    }
    private func optionalNumber(_ value: JSONValue, path: String) throws -> Double? {
        if value == .null || value == .string("") { return nil }
        guard let n = value.number ?? value.string.flatMap(Double.init), n.isFinite, n >= 0 else { throw DataError.invalid(path) }
        return n
    }
    private func timestamp(_ value: JSONValue, fallback: Date?, path: String) throws -> Date {
        if value == .null, let fallback { return fallback }
        if let n = value.number, n.isFinite, n > 0 { return Date(timeIntervalSince1970: n / 1000) }
        if let s = value.string {
            let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let d = f.date(from: s) ?? ISO8601DateFormatter().date(from: s) { return d }
        }
        throw DataError.invalid(path)
    }
    private func dateOnly(_ value: String?) -> Date? {
        value.flatMap(MetricService.date)
    }
}
