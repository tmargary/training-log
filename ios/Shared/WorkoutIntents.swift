import AppIntents

/// The app's side of the Live Activity buttons. The system runs these intents in the app's process.
@MainActor
protocol WorkoutIntentHandling: AnyObject, Sendable {
    func logSet(id: String) async throws
    func extendRest() async
    func skipRest() async
}

@MainActor
enum WorkoutIntentHandler {
    static weak var current: (any WorkoutIntentHandling)?
}

struct LogSetFromActivityIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Log set"
    static let isDiscoverable = false
    @Parameter(title: "Set") var setID: String

    init() {}
    init(setID: String) { self.setID = setID }

    @MainActor
    func perform() async throws -> some IntentResult {
        try await WorkoutIntentHandler.current?.logSet(id: setID)
        return .result()
    }
}

struct ExtendRestIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Add 30 seconds of rest"
    static let isDiscoverable = false

    @MainActor
    func perform() async throws -> some IntentResult {
        await WorkoutIntentHandler.current?.extendRest()
        return .result()
    }
}

struct SkipRestIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Skip rest"
    static let isDiscoverable = false

    @MainActor
    func perform() async throws -> some IntentResult {
        await WorkoutIntentHandler.current?.skipRest()
        return .result()
    }
}
