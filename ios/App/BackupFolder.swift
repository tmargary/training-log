import Foundation
import TrainingCore

/// A folder the user picked outside the app, such as one in iCloud Drive. Its files stay when the app is deleted.
nonisolated struct BackupFolder: Sendable, Equatable {
    enum FolderError: BilingualError {
        case insideApp, unavailable
        func message(_ language: TrainingLanguage) -> String {
            switch self {
            case .insideApp: language.text("This folder belongs to the app and is deleted with it. Choose another one, for example in iCloud Drive.",
                                           "Այս պանակը հավելվածինն է և կջնջվի նրա հետ։ Ընտրիր մեկ այլ պանակ, օրինակ՝ iCloud Drive-ում։")
            case .unavailable: language.text("The backup folder cannot be opened. Choose it again.", "Պահուստների պանակը չի բացվում։ Ընտրիր այն կրկին։")
            }
        }
    }

    /// Keeps access to the folder after the app restarts or is updated.
    let bookmark: Data

    init(bookmark: Data) { self.bookmark = bookmark }

    init(choosing url: URL) throws {
        let own = URL.documentsDirectory.resolvingSymlinksInPath().pathComponents
        guard !url.resolvingSymlinksInPath().pathComponents.starts(with: own) else { throw FolderError.insideApp }
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
        bookmark = try url.bookmarkData()
    }

    func name() throws -> String { try open { FileManager.default.displayName(atPath: $0.path) } }

    func files() throws -> [DailyBackups.File] { try open { try DailyBackups(directory: $0).files() } }

    /// Reads one backup, downloading it first when iCloud keeps it elsewhere.
    func read(_ file: DailyBackups.File) throws -> Data {
        try open { _ in try Self.coordinate(.reading, file.url) { try Data(contentsOf: $0) } }
    }

    func save(_ data: TrainingData, on date: Date = Date()) throws { try write { try $0.save(data, on: date) } }

    /// Starts using the folder. A file already there for today, for example from before a reinstall, is kept under another name.
    func connect(on date: Date = Date()) throws { try write { try $0.setAside(date) } }

    private func write(_ work: (DailyBackups) throws -> Void) throws {
        try open { try Self.coordinate(.writing, $0) { try work(DailyBackups(directory: $0)) } }
    }

    private func open<Result>(_ work: (URL) throws -> Result) throws -> Result {
        var isStale = false
        guard let url = try? URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &isStale) else { throw FolderError.unavailable }
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
        guard FileManager.default.fileExists(atPath: url.path) else { throw FolderError.unavailable }
        return try work(url)
    }

    private enum Access { case reading, writing }

    /// Runs `work` while other apps and iCloud leave the file alone. Turns the coordinator's callback into a normal throwing call.
    private static func coordinate<Result>(_ access: Access, _ url: URL, work: (URL) throws -> Result) throws -> Result {
        var error: NSError?
        var result: Swift.Result<Result, any Error>?
        func run(_ url: URL) { result = Swift.Result { try work(url) } }
        let coordinator = NSFileCoordinator()
        switch access {
        case .reading: coordinator.coordinate(readingItemAt: url, error: &error, byAccessor: run)
        case .writing: coordinator.coordinate(writingItemAt: url, error: &error, byAccessor: run)
        }
        if let error { throw error }
        guard let result else { throw FolderError.unavailable }
        return try result.get()
    }
}

nonisolated extension BackupFolder {
    private static var key: String { "training.backup.folder" + (UITestSupport.storeID.map { "." + $0 } ?? "") }

    /// The chosen folder, or nil while backups are kept in the app only.
    static var current: BackupFolder? {
        get { UserDefaults.standard.data(forKey: key).map(BackupFolder.init(bookmark:)) }
        set { UserDefaults.standard.set(newValue?.bookmark, forKey: key) }
    }
}
