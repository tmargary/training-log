import Foundation
import SwiftData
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
final class LocalWorkoutRepository: TrainingDataRepository {
    private let container: ModelContainer
    private let context: ModelContext
    private let saveContext: (ModelContext) throws -> Void

    init(inMemory: Bool = false, storageURL: URL? = nil, saveContext: @escaping (ModelContext) throws -> Void = { try $0.save() }) throws {
        self.saveContext = saveContext
        var name = "TrainingLog"
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-ui-test-store-id"),
           arguments.indices.contains(index + 1), let id = UUID(uuidString: arguments[index + 1]) {
            name = "UITest-" + id.uuidString
        }
        #endif
        let schema = Schema([StoredWorkout.self, StoredLibrary.self])
        let configuration: ModelConfiguration
        if let storageURL {
            configuration = ModelConfiguration(name, schema: schema, url: storageURL, cloudKitDatabase: .none)
        } else {
            configuration = ModelConfiguration(name, schema: schema, isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none)
        }
        container = try ModelContainer(for: schema, configurations: [configuration])
        context = ModelContext(container)
        context.autosaveEnabled = false
    }

    func load() throws -> [WorkoutSession] {
        try context.fetch(FetchDescriptor<StoredWorkout>()).map { record in
            let workout = try JSONDecoder().decode(WorkoutSession.self, from: record.payload)
            guard workout.id == record.id else { throw WorkoutError.duplicateRecord }
            return workout
        }.sorted(by: Self.order)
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
        do { try saveContext(context) } catch {
            context.rollback()
            throw error
        }
    }

    func loadData() throws -> TrainingData {
        let metadata = try context.fetch(FetchDescriptor<StoredLibrary>()).first
        var data = try metadata.map { try JSONDecoder().decode(TrainingData.self, from: $0.payload) } ?? TrainingData()
        data.workouts = try load()
        return data
    }

    func commit(_ data: TrainingData, replacing expected: TrainingData, isImport: Bool = false) throws {
        guard try loadData() == expected else { throw DataError.changedSincePreview }
        try data.validate()
        var ordered = data
        ordered.workouts.sort(by: Self.order)
        let encoded = try JSONEncoder().encode(ordered)
        let before = try JSONEncoder().encode(expected)
        let payloads = try ordered.workouts.map { ($0.id, try JSONEncoder().encode($0)) }
        do {
            let records = try context.fetch(FetchDescriptor<StoredWorkout>())
            let ids = Set(ordered.workouts.map(\.id))
            for record in records where !ids.contains(record.id) { context.delete(record) }
            for (id, payload) in payloads {
                if let record = records.first(where: { $0.id == id }) { record.payload = payload }
                else { context.insert(StoredWorkout(id: id, payload: payload)) }
            }
            let metadata: StoredLibrary
            if let old = try context.fetch(FetchDescriptor<StoredLibrary>()).first { metadata = old }
            else { metadata = StoredLibrary(payload: encoded); context.insert(metadata) }
            metadata.payload = encoded
            if isImport { metadata.beforeImport = before; metadata.afterImport = encoded }
            try saveContext(context)
        } catch { context.rollback(); throw error }
    }

    func undoImport() throws -> TrainingData {
        guard let metadata = try context.fetch(FetchDescriptor<StoredLibrary>()).first,
              let before = metadata.beforeImport, let after = metadata.afterImport else { throw DataError.cannotUndo }
        let current = try loadData()
        let checkpoint = ImportCheckpoint(before: try JSONDecoder().decode(TrainingData.self, from: before), after: try JSONDecoder().decode(TrainingData.self, from: after))
        let restored = try checkpoint.restored(replacing: current)
        try commit(restored, replacing: current)
        return restored
    }

    private static func order(_ a: WorkoutSession, _ b: WorkoutSession) -> Bool {
        a.startedAt == b.startedAt ? a.id.uuidString < b.id.uuidString : a.startedAt > b.startedAt
    }
}

@Model
final class StoredLibrary {
    var payload: Data
    var beforeImport: Data?
    var afterImport: Data?
    init(payload: Data) { self.payload = payload }
}

