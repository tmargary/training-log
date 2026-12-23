import Foundation
import TrainingCore

/// One backup file per day in the app's folder in Files. Later changes on the same day update that day's file.
nonisolated struct DailyBackups: Sendable {
    struct File: Identifiable, Hashable, Sendable {
        /// Day of the backup, as `yyyy-MM-dd`.
        let day: String
        let url: URL
        var id: String { day }
    }

    static let kept = 14
    private static let prefix = "training-log-", suffix = ".json"
    let directory: URL

    init(directory: URL) { self.directory = directory }

    /// `Files → On My iPhone → Training Log → Backups`.
    static func standard() -> DailyBackups { DailyBackups(directory: .documentsDirectory.appending(path: "Backups", directoryHint: .isDirectory)) }

    /// Newest first.
    func files() throws -> [File] {
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil).compactMap { url in
            let name = url.lastPathComponent
            guard name.hasPrefix(Self.prefix), name.hasSuffix(Self.suffix) else { return nil }
            let day = String(name.dropFirst(Self.prefix.count).dropLast(Self.suffix.count))
            return MetricService.date(day).map { _ in File(day: day, url: url) }
        }.sorted { $0.day > $1.day }
    }

    /// Writes the day's file and removes the oldest ones. An empty store is never backed up.
    func save(_ data: TrainingData, on date: Date = Date()) throws {
        guard data != TrainingData() else { return }
        let bytes = try BackupService().export(data)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try bytes.write(to: directory.appending(path: Self.prefix + MetricService.day(date) + Self.suffix), options: .atomic)
        for file in try files().dropFirst(Self.kept) { try FileManager.default.removeItem(at: file.url) }
    }
}
