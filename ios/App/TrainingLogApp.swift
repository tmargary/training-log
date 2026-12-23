import SwiftUI
import TrainingCore

@main
struct TrainingLogApp: App {
    init() {
        // Both must be ready before the system delivers an action to an app it started in the background.
        WorkoutIntentHandler.current = WorkoutSessionModel.shared
        RestNotifications.shared.register()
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
        .task { model.open() }
        .onOpenURL { if $0 == WorkoutLink.workout { model.request = .show } }
        .modifier(LiveActivitySync(model: model, language: language))
        .modifier(DailyBackupSaver(store: model.store))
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
    @State private var offer = PlanOffer()
    /// The workout grows out of the Today card only when it was opened there.
    @State private var opensFromCard = false
    @Namespace private var zoom
    private static let workoutCard = "workout-card"

    var body: some View {
        TabView(selection: $tab) {
            Tab(language.text("Today", "Այսօր"), systemImage: "figure.strengthtraining.traditional", value: 0) {
                NavigationStack {
                    TodayView(store: store, language: language, isCovered: showWorkout, cardID: Self.workoutCard, zoom: zoom) {
                        if store.start() { openWorkout(fromCard: true) }
                    }
                }
            }
            Tab(language.text("History", "Պատմություն"), systemImage: "calendar", value: 1) {
                NavigationStack { HistoryView(store: store, language: language) }
            }
            Tab(language.text("Library", "Գրադարան"), systemImage: "dumbbell", value: 2) {
                NavigationStack { LibraryView(store: store, language: language) { openWorkout() } }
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
        .tabBarMinimizeBehavior(.onScrollDown)
        .workoutBar(store.active, offer: offer, model: model, language: language) { openWorkout() }
        .environment(offer)
        .environment(\.bodyFigure, store.data.trainingPreferences.figure)
        .onChange(of: model.request, initial: true) { _, request in
            guard let request else { return }
            model.request = nil
            if store.active != nil || (request == .startOrResume && store.start()) { openWorkout() }
        }
        .sheet(isPresented: $showWorkout) {
            NavigationStack { ActiveWorkoutView(store: store, model: model, language: language) { showWorkout = false } }
                .environment(\.bodyFigure, store.data.trainingPreferences.figure)
                .zoomDestination(Self.workoutCard, in: opensFromCard ? zoom : nil)
        }
        .alert(language.text("Could not complete", "Չհաջողվեց ավարտել"), isPresented: Binding(
            get: { store.errorMessage != nil && !showWorkout }, set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { store.errorMessage = nil }
        } message: { Text(store.errorMessage ?? "") }
    }

    private func openWorkout(fromCard: Bool = false) {
        opensFromCard = fromCard
        showWorkout = true
    }
}
