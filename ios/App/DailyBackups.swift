import Foundation
import TrainingCore

/// One backup file per day in the app's folder in Files. Later changes on the same day update that day's file.
nonisolated struct DailyBackups: Sendable {
    struct File: Identifiable, Hashable, Sendable {
        /// Day of the backup, as `yyyy-MM-dd`.
        let day: String
        /// Number of a copy that was set aside, or nil for the day's own file.
        let copy: Int?
        let url: URL
        var id: String { url.lastPathComponent }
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
            let label = name.dropFirst(Self.prefix.count).dropLast(Self.suffix.count)
            let day = String(label.prefix(10)), rest = label.dropFirst(10)
            let copy = rest.hasPrefix("-") ? Int(rest.dropFirst()) : nil
            guard MetricService.date(day) != nil, rest.isEmpty || copy != nil else { return nil }
            return File(day: day, copy: copy, url: url)
        }.sorted { ($0.day, -($0.copy ?? 0)) > ($1.day, -($1.copy ?? 0)) }
    }

    /// Keeps an existing file of that day under a numbered name, so the next save does not replace it.
    func setAside(_ date: Date) throws {
        let existing = url(for: date)
        guard FileManager.default.fileExists(atPath: existing.path) else { return }
        let day = MetricService.day(date)
        let copy = (try files().filter { $0.day == day }.compactMap(\.copy).max() ?? 0) + 1
        try FileManager.default.moveItem(at: existing, to: url(day + "-\(copy)"))
    }

    private func url(for date: Date) -> URL { url(MetricService.day(date)) }
    private func url(_ label: String) -> URL { directory.appending(path: Self.prefix + label + Self.suffix) }

    /// Writes the day's file and removes the oldest ones, but no copies that were set aside. An empty store is never backed up.
    func save(_ data: TrainingData, on date: Date = Date()) throws {
        guard data != TrainingData() else { return }
        let bytes = try BackupService().export(data)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try bytes.write(to: url(for: date), options: .atomic)
        for file in try files().filter({ $0.copy == nil }).dropFirst(Self.kept) { try FileManager.default.removeItem(at: file.url) }
    }
}
