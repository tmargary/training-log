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
    static let standsInForModel = isActive && ProcessInfo.processInfo.environment["UI_TEST_AI"] != nil
    private static var incomingSession = ProcessInfo.processInfo.environment["UI_TEST_INCOMING"]
    /// Stands in for a session shared to the app, once.
    static func takeIncomingSession() -> String? {
        guard isActive else { return nil }
        defer { incomingSession = nil }
        return incomingSession
    }
    /// How long the closed ring of a finished workout stays. Left out, it is not shown at all.
    static let finishSeconds = ProcessInfo.processInfo.environment["UI_TEST_FINISH"].flatMap { Double($0) }
    #else
    static let isActive = false
    static let importFile: Data? = nil
    static let nextExerciseSeconds: Double? = nil
    static let finishSeconds: Double? = nil
    static let standsInForModel = false
    static func takeIncomingSession() -> String? { nil }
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
