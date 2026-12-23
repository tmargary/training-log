import SwiftUI
import TrainingCore

/// Updates the Live Activity when the workout, the timer or the settings change, and when the app is left or reopened.
struct LiveActivitySync: ViewModifier {
    let model: WorkoutSessionModel
    let language: TrainingLanguage
    @Environment(\.scenePhase) private var phase
    @AppStorage(WorkoutPreference.showsLiveActivity) private var isEnabled = true

    func body(content: Content) -> some View {
        content
            .onChange(of: model.snapshot, initial: true) { sync() }
            .onChange(of: isEnabled) { sync() }
            .onChange(of: phase) {
                // Storage can be locked right after a restart, so opening it is tried again.
                if phase == .active { model.open() }
                sync()
            }
            .onChange(of: language, initial: true) {
                RestNotifications.shared.register(language: language)
                sync()
            }
    }

    private func sync() { Task { await model.syncActivity() } }
}
