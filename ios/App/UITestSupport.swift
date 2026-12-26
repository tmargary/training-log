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

    /// A file to import without the system's file picker.
    static let importFile = isActive ? ProcessInfo.processInfo.environment["UI_TEST_IMPORT"].map { Data($0.utf8) } : nil

    /// How long the next exercise is shown after one is done. Left out, it is not shown at all.
    static let nextExerciseSeconds = ProcessInfo.processInfo.environment["UI_TEST_NEXT_EXERCISE"].flatMap { Double($0) }
    /// Stands in for the language model, which the simulator does not have.
    nonisolated static let standsInForModel = ProcessInfo.processInfo.arguments.contains("-ui-test-store-id") && ProcessInfo.processInfo.environment["UI_TEST_AI"] != nil
    /// The muscle groups the language model would read in a typed request.
    nonisolated static let requestFocus: [TrainingPreferences.Priority]? = ProcessInfo.processInfo.arguments.contains("-ui-test-store-id")
        ? ProcessInfo.processInfo.environment["UI_TEST_REQUEST"].map { $0.split(separator: ",").compactMap { TrainingPreferences.Priority(rawValue: String($0)) } } : nil
    /// How long the closed ring of a finished workout stays. Left out, it is not shown at all.
    static let finishSeconds = ProcessInfo.processInfo.environment["UI_TEST_FINISH"].flatMap { Double($0) }
    #else
    static let isActive = false
    static let importFile: Data? = nil
    static let nextExerciseSeconds: Double? = nil
    static let finishSeconds: Double? = nil
    nonisolated static let standsInForModel = false
    nonisolated static let requestFocus: [TrainingPreferences.Priority]? = nil
    #endif

    /// Identifier of the isolated store, or nil outside UI tests.
    nonisolated static let storeID: String? = {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-ui-test-store-id"), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
        #else
        return nil
        #endif
    }()
}
