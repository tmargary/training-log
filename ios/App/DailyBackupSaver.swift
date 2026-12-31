import SwiftUI
import TrainingCore
import os

/// Saves the day's backup shortly after a change, and at once when the app is left.
struct DailyBackupSaver: ViewModifier {
    let store: WorkoutStore?
    @Environment(\.scenePhase) private var phase
    @State private var saved: TrainingData?
    /// Why the last backup failed. Settings shows it, because nothing else would.
    nonisolated static let errorKey = "backup.error"
    private static let logger = Logger(subsystem: "com.tigran.traininglog", category: "Backup")

    func body(content: Content) -> some View {
        content
            .task(id: store?.data) {
                // Waits for a pause, so logging several sets writes one file.
                try? await Task.sleep(for: .seconds(3))
                if !Task.isCancelled { await save() }
            }
            .onChange(of: phase) { _, phase in if phase == .background { saveBeforeSuspension() } }
    }

    private func save() async {
        guard let data = store?.data, data != saved else { return }
        do {
            let folder = BackupFolder.current
            try await inBackground {
                try DailyBackups.current.save(data)
                try folder?.save(data)
            }
            saved = data
            UserDefaults.standard.removeObject(forKey: Self.errorKey)
        } catch {
            UserDefaults.standard.set(error.userMessage, forKey: Self.errorKey)
            Self.logger.error("Daily backup failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Asks the system for the moment it takes to finish writing.
    private func saveBeforeSuspension() {
        let application = UIApplication.shared
        var identifier = UIBackgroundTaskIdentifier.invalid
        func end() {
            application.endBackgroundTask(identifier)
            identifier = .invalid
        }
        identifier = application.beginBackgroundTask { end() }
        Task { await save(); end() }
    }
}

nonisolated extension DailyBackups {
    /// The real folder, or a separate one for each UI-test store.
    static let current: DailyBackups = {
        guard let id = UITestSupport.storeID else { return standard() }
        return DailyBackups(directory: .temporaryDirectory.appending(path: "Backups-" + id, directoryHint: .isDirectory))
    }()
}
