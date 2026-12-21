import Foundation
import SwiftData
import SwiftUI
import TrainingCore

@Model
final class StoredWorkout {
    @Attribute(.unique) var id: UUID
    var payload: Data

    init(id: UUID, payload: Data) {
        self.id = id
        self.payload = payload
    }
}

@MainActor
final class LocalWorkoutRepository: WorkoutRepository {
    private let container: ModelContainer
    private let context: ModelContext

    init() throws {
        var name = "TrainingLog"
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-ui-test-store-id"),
           arguments.indices.contains(index + 1), let id = UUID(uuidString: arguments[index + 1]) {
            name = "UITest-" + id.uuidString
        }
        #endif
        let schema = Schema([StoredWorkout.self])
        let configuration = ModelConfiguration(name, schema: schema, cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: [configuration])
        context = ModelContext(container)
        context.autosaveEnabled = false
    }

    func load() throws -> [WorkoutSession] {
        try context.fetch(FetchDescriptor<StoredWorkout>()).map { record in
            let workout = try JSONDecoder().decode(WorkoutSession.self, from: record.payload)
            guard workout.id == record.id else { throw WorkoutError.duplicateRecord }
            return workout
        }.sorted { $0.startedAt > $1.startedAt }
    }

    func save(_ session: WorkoutSession) throws {
        let existing = try load()
        try WorkoutWritePolicy.validate(session, against: existing)
        let payload = try JSONEncoder().encode(session)
        let id = session.id
        let descriptor = FetchDescriptor<StoredWorkout>(predicate: #Predicate { $0.id == id })
        if let record = try context.fetch(descriptor).first {
            record.payload = payload
        } else {
            context.insert(StoredWorkout(id: id, payload: payload))
        }
        do { try context.save() } catch {
            context.rollback()
            throw error
        }
    }
}

@MainActor
final class WorkoutStore: ObservableObject {
    @Published private(set) var workouts: [WorkoutSession] = []
    @Published var errorMessage: String?
    private let repository: any WorkoutRepository
    let catalog: [ExerciseDefinition]

    init(repository: any WorkoutRepository, catalog: [ExerciseDefinition]) throws {
        self.repository = repository
        self.catalog = catalog
        workouts = try repository.load()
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
            if let index = workouts.firstIndex(where: { $0.id == session.id }) {
                workouts[index] = session
            } else { workouts.insert(session, at: 0) }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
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
}
