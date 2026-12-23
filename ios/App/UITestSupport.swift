import Foundation
import TrainingCore

/// Behaviour that only applies while UI tests drive a debug build.
@MainActor
enum UITestSupport {
    #if DEBUG
    static let isActive = ProcessInfo.processInfo.arguments.contains("-ui-test-store-id")

    /// Loads sample data only into an empty, isolated UI-test store. Never touches the real store.
    static func seed(_ store: WorkoutStore) throws {
        let process = ProcessInfo.processInfo
        guard let index = process.arguments.firstIndex(of: "-ui-test-store-id"),
              process.arguments.indices.contains(index + 1), UUID(uuidString: process.arguments[index + 1]) != nil,
              let seed = process.environment["UI_TEST_SEED"], store.data == TrainingData() else { return }
        guard store.importData(try store.previewImport(Data(seed.utf8))) else { throw CocoaError(.coderInvalidValue) }
    }
    #else
    static let isActive = false
    #endif
}
