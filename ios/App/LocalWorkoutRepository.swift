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
    /// Mirrors storage. This repository is the only writer, and the value changes only after a successful save.
    private var cached: TrainingData?
    private let saveContext: (ModelContext) throws -> Void
    /// Armenian names for workouts that were stored before the library had them.
    private let armenianNames: [String: String]

    init(inMemory: Bool = false, storageURL: URL? = nil, armenianNames: [String: String] = [:], saveContext: @escaping (ModelContext) throws -> Void = { try $0.save() }) throws {
        self.saveContext = saveContext
        self.armenianNames = armenianNames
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

    func load() throws -> [WorkoutSession] { try loadData().workouts }

    /// Reads storage once. Later calls return the value this repository last wrote or read.
    func loadData() throws -> TrainingData {
        if let cached { return cached }
        let metadata = try context.fetch(FetchDescriptor<StoredLibrary>()).first
        var data = try metadata.map { try JSONDecoder().decode(TrainingData.self, from: $0.payload) } ?? TrainingData()
        data.workouts = try context.fetch(FetchDescriptor<StoredWorkout>()).map { record in
            var workout = try JSONDecoder().decode(WorkoutSession.self, from: record.payload)
            workout.addArmenianNames(armenianNames)
            guard workout.id == record.id else { throw WorkoutError.duplicateRecord }
            return workout
        }.sorted(by: Self.order)
        cached = data
        return data
    }

    func save(_ session: WorkoutSession) throws {
        var data = try loadData()
        try WorkoutWritePolicy.validate(session, against: data.workouts)
        data.workouts.removeAll { $0.id == session.id }
        data.workouts.insert(session, at: data.workouts.firstIndex { Self.order(session, $0) } ?? data.workouts.endIndex)
        try transaction { try write([session]) }
        cached = data
    }

    /// Writes only workouts that differ from storage, and the library record only when it changed.
    func commit(_ data: TrainingData, replacing expected: TrainingData, isImport: Bool = false) throws {
        let current = try loadData()
        guard current == expected else { throw DataError.changedSincePreview }
        try data.validate()
        var ordered = data
        ordered.workouts.sort(by: Self.order)
        let stored = Dictionary(current.workouts.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let kept = Set(ordered.workouts.map(\.id))
        let removed = stored.keys.filter { !kept.contains($0) }
        try transaction {
            if !removed.isEmpty { try context.fetch(Self.records(removed)).forEach(context.delete) }
            try write(ordered.workouts.filter { stored[$0.id] != $0 })
            if isImport || ordered.collections != current.collections || ordered.sourceFiles != current.sourceFiles {
                try writeLibrary(ordered, before: isImport ? expected : nil)
            }
        }
        // Undo compares with decoded checkpoints, so read an import back in the same form.
        cached = isImport ? nil : ordered
    }

    private func write(_ workouts: [WorkoutSession]) throws {
        guard !workouts.isEmpty else { return }
        let records = try context.fetch(Self.records(workouts.map(\.id)))
        let existing = Dictionary(records.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for workout in workouts {
            let payload = try JSONEncoder().encode(workout)
            if let record = existing[workout.id] { record.payload = payload }
            else { context.insert(StoredWorkout(id: workout.id, payload: payload)) }
        }
    }

    /// Workouts live in their own records, so the library payload leaves them out. Import checkpoints are complete.
    private func writeLibrary(_ data: TrainingData, before: TrainingData?) throws {
        var library = data
        library.workouts = []
        let payload = try JSONEncoder().encode(library)
        let metadata: StoredLibrary
        if let old = try context.fetch(FetchDescriptor<StoredLibrary>()).first { metadata = old; metadata.payload = payload }
        else { metadata = StoredLibrary(payload: payload); context.insert(metadata) }
        if let before {
            metadata.beforeImport = try JSONEncoder().encode(before)
            metadata.afterImport = try JSONEncoder().encode(data)
        }
    }

    private func transaction(_ changes: () throws -> Void) throws {
        do { try changes(); try saveContext(context) } catch { context.rollback(); throw error }
    }

    private static func records(_ ids: [UUID]) -> FetchDescriptor<StoredWorkout> {
        FetchDescriptor(predicate: #Predicate { ids.contains($0.id) })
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

