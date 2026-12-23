import AppIntents
import TrainingCore

/// Actions for Siri, Shortcuts, Spotlight and the Action button.
struct OpenWorkoutIntent: AppIntent {
    static let title: LocalizedStringResource = "Start or resume workout"
    static let description = IntentDescription("Opens the current workout, or starts a new one.")
    static let supportedModes: IntentModes = .foreground

    @MainActor
    func perform() async throws -> some IntentResult {
        WorkoutSessionModel.shared.open()
        WorkoutSessionModel.shared.request = .startOrResume
        return .result()
    }
}

struct LogNextSetIntent: AppIntent {
    static let title: LocalizedStringResource = "Log next set"
    static let description = IntentDescription("Logs the next set with the weight and reps shown in the app, and starts the rest timer.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let language = TrainingLanguage.current
        let model = WorkoutSessionModel.shared
        do {
            let logged = try model.logNextSet()
            await model.syncActivity()
            let text = logged.map { "\($0.exercise.definition.name(language)), \($0.detail(language))" } ?? ""
            return .result(dialog: "\(language.text("Logged", "Գրանցված է")): \(text)")
        } catch { return .result(dialog: "\(error.userMessage)") }
    }
}

struct StartRestIntent: AppIntent {
    static let title: LocalizedStringResource = "Start rest timer"
    static let description = IntentDescription("Starts a rest countdown for the current workout.")
    @Parameter(title: "Seconds", default: 90, inclusiveRange: (10, 600)) var seconds: Int

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let language = TrainingLanguage.current
        let model = WorkoutSessionModel.shared
        do {
            try model.startRest(seconds: seconds)
            await model.syncActivity()
            return .result(dialog: "\(language.text("Rest", "Հանգիստ")): \(language.seconds(seconds))")
        } catch { return .result(dialog: "\(error.userMessage)") }
    }
}

struct WorkoutShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: OpenWorkoutIntent(), phrases: ["Start my workout in \(.applicationName)", "Open my workout in \(.applicationName)"],
                    shortTitle: "Workout", systemImageName: "figure.strengthtraining.traditional")
        AppShortcut(intent: LogNextSetIntent(), phrases: ["Log my set in \(.applicationName)", "Log next set in \(.applicationName)"],
                    shortTitle: "Log set", systemImageName: "checkmark.circle")
        AppShortcut(intent: StartRestIntent(), phrases: ["Start rest in \(.applicationName)", "Start my rest timer in \(.applicationName)"],
                    shortTitle: "Rest", systemImageName: "timer")
    }
}
