import SwiftUI
import TrainingCore
import os

/// Saves the day's backup shortly after a change, and at once when the app is left.
struct DailyBackupSaver: ViewModifier {
    let store: WorkoutStore?
    @Environment(\.scenePhase) private var phase
    @State private var saved: TrainingData?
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
            try await inBackground { try DailyBackups.current.save(data) }
            saved = data
        } catch { Self.logger.error("Daily backup failed: \(error.localizedDescription, privacy: .public)") }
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
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-ui-test-store-id"), arguments.indices.contains(index + 1) {
            return DailyBackups(directory: .temporaryDirectory.appending(path: "Backups-" + arguments[index + 1], directoryHint: .isDirectory))
        }
        #endif
        return standard()
    }()
}
