import SwiftUI
import TrainingCore
import UniformTypeIdentifiers

/// A JSON file that is written only when it is shared.
struct ExportFile: Transferable {
    let name: String
    let contents: @Sendable () throws -> Data

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .json) { file in
            let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appending(path: file.name)
            try file.contents().write(to: url, options: .completeFileProtection)
            return SentTransferredFile(url)
        }
    }

    /// One workout as a backup file, which this app and the web app can import.
    static func workout(_ workout: WorkoutSession) -> ExportFile {
        ExportFile(name: "workout-\(MetricService.day(workout.startedAt)).json") { try BackupService().exportWeb(TrainingData(workouts: [workout])) }
    }

    /// Names and muscles of the listed exercises.
    @MainActor
    static func exerciseList(_ store: WorkoutStore) -> ExportFile {
        let rows = store.catalog.map { exercise in
            let roles = store.profiles[exercise.id]?.roles ?? [:]
            return Row(id: exercise.id, name: exercise.en, armenianName: exercise.hy, unit: exercise.unit.rawValue,
                       primaryMuscles: MuscleNames.order.filter { roles[$0, default: 0] >= 1 },
                       assistingMuscles: MuscleNames.order.filter { (0.01..<1).contains(roles[$0, default: 0]) })
        }
        return ExportFile(name: "training-log-exercises.json") {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            return try encoder.encode(List(exercises: rows))
        }
    }

    private struct List: Encodable { var app = "w26", scope = "exercise-library"; let exercises: [Row] }
    private struct Row: Encodable, Sendable {
        let id: String, name: String, armenianName: String, unit: String
        let primaryMuscles: [String], assistingMuscles: [String]
    }
}

struct ExportLink: View {
    let title: String
    let file: ExportFile

    var body: some View {
        ShareLink(item: file, preview: SharePreview(file.name)) { Label(title, systemImage: "doc") }
    }
}

extension WorkoutSession {
    /// The workout as text for messages and notes.
    @MainActor
    func shareText(_ language: TrainingLanguage, store: WorkoutStore) -> String {
        let day = startedAt.formatted(Date.FormatStyle(date: .long, time: .shortened, locale: language.locale))
        let exercises = trainedExercises.map { exercise in
            ([exercise.definition.name(language)] + store.measure(of: exercise.definition).lines(exercise.sets.filter(\.isLogged), language).map { "  " + $0 }
                + [exercise.note].compactMap { $0 }.filter { !$0.isEmpty }.map { "  " + $0 }).joined(separator: "\n")
        }
        return ([day + "\n" + facts(language)] + exercises + [note].compactMap { $0 }.filter { !$0.isEmpty }).joined(separator: "\n\n")
    }
}
