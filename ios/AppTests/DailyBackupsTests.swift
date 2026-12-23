import Foundation
import Testing
import TrainingCore
@testable import TrainingLog

@MainActor
struct DailyBackupsTests {
    private let backups = DailyBackups(directory: .temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory))
    private let start = Date(timeIntervalSince1970: 1_797_000_000)

    private func data(kg: Decimal) -> TrainingData {
        TrainingData(collections: ["weights": .object(["2026-12-22": .object(["kg": .number(kg)])])])
    }

    @Test func `keeps one file a day with the latest data`() throws {
        try backups.save(data(kg: 75), on: start)
        try backups.save(data(kg: 74), on: start.addingTimeInterval(60))
        let file = try #require(try backups.files().first)
        #expect(try backups.files().count == 1)
        let plan = try BackupService().replacement(Data(contentsOf: file.url), existing: data(kg: 90), catalog: [])
        #expect(plan.after == data(kg: 74))
        #expect(plan.before == data(kg: 90))
    }

    @Test func `removes the oldest files and leaves others alone`() throws {
        try FileManager.default.createDirectory(at: backups.directory, withIntermediateDirectories: true)
        let other = backups.directory.appending(path: "my-notes.json")
        try Data("{}".utf8).write(to: other)
        for day in 0..<20 { try backups.save(data(kg: 75), on: start.addingTimeInterval(Double(day) * 86_400)) }
        let files = try backups.files()
        #expect(files.count == DailyBackups.kept)
        #expect(files.first?.day == MetricService.day(start.addingTimeInterval(19 * 86_400)))
        #expect(FileManager.default.fileExists(atPath: other.path))
    }

    @Test func `never saves an empty store`() throws {
        try backups.save(TrainingData(), on: start)
        #expect(try backups.files().isEmpty)
    }

    @Test func `a chosen folder keeps what was there before a reinstall`() throws {
        try FileManager.default.createDirectory(at: backups.directory, withIntermediateDirectories: true)
        let folder = try BackupFolder(choosing: backups.directory)
        try folder.save(data(kg: 75), on: start)

        // A new installation only knows the folder once it is chosen again.
        let reopened = BackupFolder(bookmark: try BackupFolder(choosing: backups.directory).bookmark)
        try reopened.connect(on: start)
        try reopened.save(data(kg: 60), on: start)
        let files = try reopened.files()
        #expect(files.map(\.copy) == [nil, 1])
        let earlier = try BackupService().replacement(reopened.read(files[1]), existing: TrainingData(), catalog: [])
        #expect(earlier.after == data(kg: 75))
    }

    @Test func `refuses a folder that is deleted with the app`() {
        #expect(throws: BackupFolder.FolderError.insideApp) { try BackupFolder(choosing: .documentsDirectory.appending(path: "Backups")) }
    }

    @Test func `restoring can be undone`() throws {
        let store = try WorkoutStore(repository: LocalWorkoutRepository(inMemory: true), catalog: WorkoutStore.bundledCatalog())
        #expect(store.updateData { $0 = data(kg: 75) })
        try backups.save(store.data, on: start)
        #expect(store.updateData { $0 = data(kg: 60) })
        let file = try #require(try backups.files().first)
        #expect(store.importData(try store.previewReplacement(Data(contentsOf: file.url))))
        #expect(store.data == data(kg: 75))
        store.undoImport()
        #expect(store.data == data(kg: 60))
    }
}
