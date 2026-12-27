import Foundation
import SwiftUI
import TrainingCore

@MainActor
@Observable
final class WorkoutStore {
    private(set) var data: TrainingData {
        didSet {
            if data.records("exercises") != oldValue.records("exercises") || trainedLibrary(data) != trainedLibrary(oldValue) { rebuildCatalog() }
        }
    }
    /// Bundled exercises with the user's changes and additions, and library exercises that were trained, sorted by identifier.
    private(set) var catalog: [ExerciseDefinition] = []
    /// The rest of the exercise library.
    private(set) var library: [ExerciseDefinition] = []
    var errorMessage: String?
    /// Muscles, technique and pictures of every known exercise, with the muscles the user chose for their own.
    private(set) var profiles: [String: ExerciseProfile]
    private let bundledProfiles: [String: ExerciseProfile]
    let aliases: [String: String]
    private var exercisesByID: [String: ExerciseDefinition] = [:]
    private let repository: any TrainingDataRepository
    let bundledExercises: [ExerciseDefinition]
    private let libraryExercises: [LibraryExercise]
    private let libraryIDs: Set<String>

    var workouts: [WorkoutSession] { data.workouts }

    init(repository: any TrainingDataRepository, catalog: [ExerciseDefinition]) throws {
        self.repository = repository
        self.bundledExercises = catalog
        let libraryExercises = try Self.resource("ExerciseLibrary", as: [LibraryExercise].self)
        self.libraryExercises = libraryExercises
        libraryIDs = Set(libraryExercises.map(\.id))
        bundledProfiles = try Self.resource("ExerciseProfiles", as: [String: ExerciseProfile].self)
            .merging(libraryExercises.map { ($0.id, $0.profile) }) { bundled, _ in bundled }
        profiles = bundledProfiles
        aliases = try Self.resource("ExerciseAliases", as: [String: String].self)
        data = try repository.loadData()
        try data.validate()
        rebuildCatalog()
        guard workouts.filter({ $0.status == .active }).count <= 1 else {
            throw WorkoutError.activeWorkoutExists
        }
    }

    private func rebuildCatalog() {
        profiles = bundledProfiles.merging(data.ownProfiles(known: bundledProfiles)) { bundled, _ in bundled }
        exercisesByID = Dictionary((bundledExercises + libraryExercises.map(\.definition)).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for (id, record) in data.records("exercises") {
            guard let name = record["name"].string, !name.isEmpty else { continue }
            let unit = record["unit"].string.flatMap(ExerciseUnit.init(rawValue:)) ?? exercisesByID[id]?.unit ?? .reps
            exercisesByID[id] = ExerciseDefinition(id: id, en: name, hy: record["hy"].string ?? name, unit: unit)
        }
        let listed = trainedLibrary(data).union(data.records("exercises").keys)
        let hidden = Set(libraryExercises.filter { !listed.contains($0.id) }.map(\.id))
        catalog = exercisesByID.values.filter { !hidden.contains($0.id) }.sorted { $0.id < $1.id }
        library = libraryExercises.filter { $0.twin == nil && hidden.contains($0.id) }.map(\.definition)
    }

    private func trainedLibrary(_ data: TrainingData) -> Set<String> {
        libraryIDs.intersection(data.workouts.lazy.flatMap(\.exercises).map(\.definition.id))
    }

    /// The app's own exercises, in the order the planner prefers them.
    var builtInExercises: [ExerciseDefinition] { bundledExercises + libraryExercises.filter { $0.twin == nil }.map(\.definition) }

    /// Exercises that a name can stand for: the app's own and the user's.
    var matchCandidates: [ExerciseDefinition] {
        let builtIn = builtInExercises
        return builtIn + data.ownExercises(except: Set(builtIn.map(\.id))).map(\.exercise)
    }

    /// Recognises a new name among all exercises but the one being edited.
    func recognition(except id: String?) -> ExerciseRecognition {
        ExerciseRecognition(known: matchCandidates.filter { $0.id != id }, builtIn: builtInExercises, profiles: profiles, aliases: aliases)
    }

    /// The user's exercises without muscles, with the number of workouts they appear in.
    var unclassifiedExercises: [(exercise: ExerciseDefinition, workouts: Int)] {
        data.ownExercises(except: Set(bundledExercises.map(\.id)).union(libraryIDs)).filter { profile(for: $0.exercise.id)?.roles.isEmpty != false }
    }

    /// Whether the user added or imported the exercise.
    func isOwn(_ id: String) -> Bool { !libraryIDs.contains(id) && !bundledExercises.contains { $0.id == id } }

    /// Every known exercise, for reading files.
    private var knownExercises: [ExerciseDefinition] { Array(exercisesByID.values) }

    /// A search lists the common exercises before the rest of the library. Without one, all of them are in alphabetical order.
    func exercises(matching filter: ExerciseFilter, includingLibrary: Bool = true, _ language: TrainingLanguage) -> [ExerciseDefinition] {
        if includingLibrary, !filter.isActive { return filter.apply(to: catalog + library, profiles: profiles, language: language) }
        return filter.apply(to: catalog, library: includingLibrary ? library : [], profiles: profiles, language: language)
    }

    func exercise(_ id: String) -> ExerciseDefinition? { exercisesByID[id] }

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
        do { try session.combine(mutation); return persist(session) }
        catch { errorMessage = error.userMessage; return false }
    }

    private func persist(_ session: WorkoutSession) -> Bool {
        do {
            try repository.save(session)
            try refresh()
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.userMessage
            return false
        }
    }

    private func refresh() throws { data = try repository.loadData() }

    @discardableResult
    func updateData(_ mutation: (inout TrainingData) throws -> Void) -> Bool {
        do {
            var candidate = data; try mutation(&candidate)
            try repository.commit(candidate, replacing: data, isImport: false)
            try refresh(); errorMessage = nil; return true
        } catch { errorMessage = error.userMessage; return false }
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
        data.exercisePreferences(for: exerciseID).increment ?? profiles[exerciseID]?.increment ?? Self.standardWeightStep
    }

    /// Kilograms one tap adds or removes. Bodyweight exercises have a step of zero, so that no added weight is suggested,
    /// but the buttons must still work for those who add some.
    func weightButtonStep(for exerciseID: String) -> Double {
        let step = weightStep(for: exerciseID)
        return step > 0 ? step : Self.standardWeightStep
    }

    private static let standardWeightStep = 2.5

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
    func previewImport(_ bytes: Data) throws -> ImportPlan { try BackupService().preview(bytes, existing: data, catalog: knownExercises) }
    func previewReplacement(_ bytes: Data) throws -> ImportPlan { try BackupService().replacement(bytes, existing: data, catalog: knownExercises) }
    func importData(_ plan: ImportPlan) -> Bool { replace(plan.before) { _ in plan.after } }

    /// Records the exercises under the ones they are linked to. `undoImport` reverts it.
    func merge(_ links: [String: ExerciseLink]) -> Bool {
        replace(data) { data in
            var result = data
            for (id, link) in links.sorted(by: { $0.key < $1.key }) { try result.merge(id, into: link) }
            return result
        }
    }

    /// Stores a change to all data that can be undone until the next one.
    private func replace(_ current: TrainingData, with result: (TrainingData) throws -> TrainingData) -> Bool {
        do {
            try repository.commit(result(current), replacing: current, isImport: true)
            try refresh(); errorMessage = nil; return true
        } catch { errorMessage = error.userMessage; return false }
    }
    func undoImport() {
        do { _ = try repository.undoImport(); try refresh(); errorMessage = nil }
        catch { errorMessage = error.userMessage }
    }

    func start(_ plan: WorkoutPlan, routineID: String? = nil) -> Bool {
        begin(routineID: routineID) { session in
            for item in plan.items {
                guard let definition = exercise(item.id), (1...20).contains(item.sets) else { throw WorkoutError.missingExercise }
                try add(definition, sets: item.sets, prescription: item, to: &session)
            }
        }
    }

    /// Starts a workout planned for a day, with the weights that suit it now.
    func start(_ planned: PlannedDay) async -> Bool {
        let known = planned.exercises.filter { exercise($0.id) != nil }, data = self.data
        let items = try? await inBackground { try SharedWorkoutPlanner().prescribe(known, data: data) }
        // Without the shared rules the weights come from the last workout.
        return start(WorkoutPlan(items: items ?? PlannedDay(day: planned.day, minutes: planned.minutes, exercises: known).plan.items))
    }

    /// Exercises by identifier, for work away from the main thread.
    var definitions: [String: ExerciseDefinition] { exercisesByID }

    /// Starts a workout with the exercises, set counts and supersets of a finished one. Weights come from the usual suggestions.
    func startRepeating(_ workout: WorkoutSession) -> Bool {
        begin(routineID: workout.routineID) { session in
            let exercises = workout.trainedExercises
            for past in exercises {
                let sets = past.sets.filter { $0.isLogged && !$0.isDrop && !$0.isWarmup }.count
                try add(exercise(past.definition.id) ?? past.definition, sets: max(1, sets), prescription: nil, to: &session)
            }
            for (index, pair) in zip(exercises, exercises.dropFirst()).enumerated() where pair.0.groupID != nil && pair.0.groupID == pair.1.groupID {
                if session.exercises[index].groupID == nil { try session.groupWithNext(session.exercises[index].id) }
            }
        }
    }

    private func begin(routineID: String?, _ build: (inout WorkoutSession) throws -> Void) -> Bool {
        updateData { data in
            guard data.workouts.allSatisfy({ $0.status != .active }) else { throw WorkoutError.activeWorkoutExists }
            var session = WorkoutSession(routineID: routineID)
            try build(&session)
            guard !session.exercises.isEmpty else { throw WorkoutError.emptyWorkout }
            data.workouts.insert(session, at: 0)
        }
    }

    private func add(_ definition: ExerciseDefinition, sets: Int, prescription: PlannedExercise?, to session: inout WorkoutSession) throws {
        try session.addExercise(definition, prescription: prescription)
        guard let added = session.exercises.last else { throw WorkoutError.missingExercise }
        for _ in 1..<sets { try session.addSet(to: added.id) }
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

    /// Armenian names of the exercise library by identifier.
    static func libraryNames() throws -> [String: String] {
        Dictionary(uniqueKeysWithValues: try resource("ExerciseLibrary", as: [LibraryExercise].self).map { ($0.id, $0.hy) })
    }

    private static func resource<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
        return try JSONDecoder().decode(type, from: Data(contentsOf: url))
    }
}
