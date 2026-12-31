import SwiftUI
import TrainingCore

@main
struct TrainingLogApp: App {
    init() {
        // Both must be ready before the system delivers an action to an app it started in the background.
        WorkoutIntentHandler.current = WorkoutSessionModel.shared
        RestNotifications.shared.register()
        // Notices typing from the start.
        _ = KeyboardRemains.shared
    }

    var body: some Scene {
        WindowGroup { StartupView() }
    }
}

@MainActor
struct StartupView: View {
    private let model = WorkoutSessionModel.shared
    @AppStorage("training.language") private var languageCode = "en"
    private var language: TrainingLanguage { TrainingLanguage(rawValue: languageCode) ?? .en }
    /// Only for a fresh start of the app. UI tests go straight to the content.
    @State private var isOpening = !UITestSupport.isActive

    var body: some View {
        Group {
            if let store = model.store {
                RootView(store: store, model: model, language: language, languageCode: $languageCode)
            } else if let startupError = model.startupError {
                ContentUnavailableView {
                    Label(language.text("Cannot open training data", "Չհաջողվեց բացել մարզումների տվյալները"), systemImage: "exclamationmark.icloud")
                } description: {
                    Text(startupError)
                } actions: {
                    Button(language.text("Try again", "Կրկին փորձել"), action: model.open)
                }
            } else {
                ProgressView(language.text("Loading", "Բեռնվում է"))
            }
        }
        .overlay {
            if isOpening {
                OpeningAnimation(name: language.text("Amoor", "Ամուր")) {
                    withAnimation(.easeInOut(duration: 0.3)) { isOpening = false }
                }
                .transition(.opacity)
            }
        }
        .task { model.open() }
        .onOpenURL { if $0 == WorkoutLink.workout { model.request = .show } }
        .modifier(LiveActivitySync(model: model, language: language))
        .modifier(DailyBackupSaver(store: model.store))
        .modifier(HealthSyncing(store: model.store))
        .environment(\.locale, language.locale)
        .tint(.brand)
    }
}

@MainActor
struct RootView: View {
    let store: WorkoutStore
    let model: WorkoutSessionModel
    let language: TrainingLanguage
    @Binding var languageCode: String
    @State private var tab = 0
    @State private var showWorkout = false

    var body: some View {
        TabView(selection: $tab) {
            Tab(language.text("Today", "Այսօր"), systemImage: "figure.strengthtraining.traditional", value: 0) {
                NavigationStack {
                    TodayView(store: store, language: language, isCovered: showWorkout) {
                        if store.start() { showWorkout = true }
                    }
                }
            }
            Tab(language.text("History", "Պատմություն"), systemImage: "calendar", value: 1) {
                NavigationStack { HistoryView(store: store, language: language) }
            }
            Tab(language.text("Library", "Գրադարան"), systemImage: "dumbbell", value: 2) {
                NavigationStack { LibraryView(store: store, language: language) { showWorkout = true } }
            }
            Tab(language.text("Progress", "Առաջընթաց"), systemImage: "chart.xyaxis.line", value: 4) {
                NavigationStack { ProgressDashboard(store: store, language: language) }
            }
            Tab(language.text("Settings", "Կարգավորումներ"), systemImage: "gearshape", value: 3) {
                NavigationStack {
                    SettingsView(store: store, language: language, languageCode: $languageCode)
                }
            }
        }
        // The bar comes back while the workout covers it. It would stay small when the page it shrank on is gone afterwards.
        .tabBarMinimizeBehavior(showWorkout ? .never : .onScrollDown)
        .workoutBar(store.active, model: model, language: language) { showWorkout = true }
        .environment(\.bodyFigure, store.data.trainingPreferences.figure)
        .onChange(of: model.request, initial: true) { _, request in
            guard let request else { return }
            model.request = nil
            if store.active != nil || (request == .startOrResume && store.start()) { showWorkout = true }
        }
        .sheet(isPresented: $showWorkout, onDismiss: { UIApplication.shared.closeKeyboard() }) {
            NavigationStack { ActiveWorkoutView(store: store, model: model, language: language) { showWorkout = false } }
                .environment(\.bodyFigure, store.data.trainingPreferences.figure)
        }
        .alert(language.text("Could not complete", "Չհաջողվեց ավարտել"), isPresented: Binding(
            get: { store.errorMessage != nil && !showWorkout }, set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { store.errorMessage = nil }
        } message: { Text(store.errorMessage ?? "") }
    }
}
