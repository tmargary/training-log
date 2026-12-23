import Foundation
import SwiftUI
import TrainingCore

@MainActor
final class WorkoutStore: ObservableObject {
    @Published private(set) var workouts: [WorkoutSession] = []
    @Published var errorMessage: String?
    @Published private(set) var data: TrainingData
    private let repository: any TrainingDataRepository
    private let bundledExercises: [ExerciseDefinition]
    let profiles: [String: ExerciseProfile]
    let aliases: [String: String]
    var catalog: [ExerciseDefinition] {
        var values = Dictionary(uniqueKeysWithValues: bundledExercises.map { ($0.id, $0) })
        for (id, record) in data.records("exercises") {
            guard let name = record["name"].string, !name.isEmpty else { continue }
            let unit = record["unit"].string.flatMap(ExerciseUnit.init(rawValue:)) ?? values[id]?.unit ?? .reps
            values[id] = ExerciseDefinition(id: id, en: name, hy: record["hy"].string ?? name, unit: unit)
        }
        return values.values.sorted { $0.id < $1.id }
    }

    init(repository: any TrainingDataRepository, catalog: [ExerciseDefinition]) throws {
        self.repository = repository
        self.bundledExercises = catalog
        profiles = try Self.resource("ExerciseProfiles", as: [String: ExerciseProfile].self)
        aliases = try Self.resource("ExerciseAliases", as: [String: String].self)
        data = try repository.loadData()
        try data.validate()
        workouts = data.workouts
        guard workouts.filter({ $0.status == .active }).count <= 1 else {
            throw WorkoutError.activeWorkoutExists
        }
    }

    var active: WorkoutSession? { workouts.first { $0.status == .active } }
    var completed: [WorkoutSession] { workouts.filter { $0.status == .completed } }

    @discardableResult
    func start() -> Bool {
        if active != nil { return true }
        return persist(WorkoutSession())
    }

    @discardableResult
    func change(_ mutation: (inout WorkoutSession) throws -> Void) -> Bool {
        guard var session = active else { return false }
        do { try mutation(&session); return persist(session) }
        catch { errorMessage = error.localizedDescription; return false }
    }

    private func persist(_ session: WorkoutSession) -> Bool {
        do {
            try repository.save(session)
            try refresh()
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func refresh() throws { data = try repository.loadData(); workouts = data.workouts }

    @discardableResult
    func updateData(_ mutation: (inout TrainingData) throws -> Void) -> Bool {
        do {
            var candidate = data; try mutation(&candidate)
            try repository.commit(candidate, replacing: data, isImport: false)
            try refresh(); errorMessage = nil; return true
        } catch { errorMessage = error.localizedDescription; return false }
    }

    @discardableResult
    func edit(_ id: UUID, mutation: (inout WorkoutSession) throws -> Void) -> Bool {
        updateData { data in
            guard let index = data.workouts.firstIndex(where: { $0.id == id }) else { throw DataError.changedSincePreview }
            try mutation(&data.workouts[index])
        }
    }

    /// Runs a store operation and returns its error instead of leaving it for the global alert.
    func capturingError(_ operation: () -> Bool) -> String? {
        if operation() { return nil }
        defer { errorMessage = nil }
        return errorMessage
    }

    /// Weight step used for suggestions: the user's choice, then the catalog's, then 2.5 kg.
    func weightStep(for exerciseID: String) -> Double {
        data.exercisePreferences(for: exerciseID).increment ?? profiles[exerciseID]?.increment ?? 2.5
    }

    /// Bar weight for barbell exercises: the user's choice, then the default. Nil for other equipment.
    func barWeight(for exerciseID: String) -> Double? {
        guard let standard = profiles[exerciseID]?.bar else { return nil }
        return data.exercisePreferences(for: exerciseID).bar ?? standard
    }

    /// Finishes the active workout and returns its identifier.
    func finishActiveWorkout(at date: Date = Date()) -> UUID? {
        var id: UUID?
        return updateData { id = try $0.finishActiveWorkout(at: date) } ? id : nil
    }

    /// Stores an edited finished workout, unless the record changed after editing began.
    @discardableResult
    func apply(_ amendment: WorkoutAmendment) -> Bool {
        updateData { data in
            guard let index = data.workouts.firstIndex(of: amendment.original) else { throw WorkoutError.duplicateRecord }
            data.workouts[index] = try amendment.result()
        }
    }

    func delete(_ id: UUID) { _ = updateData { $0.workouts.removeAll { $0.id == id } } }
    func previewImport(_ bytes: Data) throws -> ImportPlan { try BackupService().preview(bytes, existing: data, catalog: catalog) }
    func importData(_ plan: ImportPlan) -> Bool {
        do {
            try repository.commit(plan.after, replacing: plan.before, isImport: true)
            try refresh(); errorMessage = nil; return true
        } catch { errorMessage = error.localizedDescription; return false }
    }
    func undoImport() {
        do { _ = try repository.undoImport(); try refresh(); errorMessage = nil }
        catch { errorMessage = error.localizedDescription }
    }

    func start(_ plan: WorkoutPlan, routineID: String? = nil) -> Bool {
        updateData { data in
            guard data.workouts.allSatisfy({ $0.status != .active }) else { throw WorkoutError.activeWorkoutExists }
            guard !plan.items.isEmpty else { throw WorkoutError.emptyWorkout }
            var session = WorkoutSession(routineID: routineID)
            for item in plan.items {
                guard let exercise = catalog.first(where: { $0.id == item.id }), (1...20).contains(item.sets) else { throw WorkoutError.missingExercise }
                try session.addExercise(exercise, prescription: item)
                let id = session.exercises.last!.id
                for _ in 1..<item.sets { try session.addSet(to: id) }
            }
            data.workouts.insert(session, at: 0)
        }
    }

    static func bundledCatalog() throws -> [ExerciseDefinition] {
        guard let url = Bundle.main.url(forResource: "ExerciseCatalog", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let entries = try JSONDecoder().decode([ExerciseDefinition].self, from: Data(contentsOf: url))
        guard !entries.isEmpty, Set(entries.map(\.id)).count == entries.count else {
            throw WorkoutError.duplicateRecord
        }
        return entries
    }

    private static func resource<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
        return try JSONDecoder().decode(type, from: Data(contentsOf: url))
    }
}
