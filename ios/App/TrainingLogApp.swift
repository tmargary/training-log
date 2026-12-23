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
    /// The workout grows out of the Today card only when it was opened there.
    @State private var opensFromCard = false
    @AppStorage(WorkoutPreference.keepsScreenOn) private var keepsScreenOn = true
    @AppStorage(WorkoutPreference.showsLiveActivity) private var showsLiveActivity = true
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
                    Form {
                        Section(language.text("Language", "Լեզու")) {
                            ForEach(TrainingLanguage.allCases, id: \.rawValue) { option in
                                Button {
                                    languageCode = option.rawValue
                                } label: {
                                    HStack {
                                        Text(option == .en ? "English" : "Հայերեն").foregroundStyle(Color.primary)
                                        Spacer()
                                        if languageCode == option.rawValue {
                                            Image(systemName: "checkmark").foregroundStyle(.green)
                                        }
                                    }
                                }
                                .accessibilityIdentifier("language-" + option.rawValue)
                                .accessibilityAddTraits(languageCode == option.rawValue ? .isSelected : [])
                            }
                        }
                        Section {
                            Toggle(language.text("Show on Lock Screen", "Ցուցադրել կողպէկրանին"), isOn: $showsLiveActivity)
                            Toggle(language.text("Keep screen on", "Էկրանը միացված պահել"), isOn: $keepsScreenOn)
                        } header: {
                            Text(language.text("During a workout", "Մարզման ընթացքում"))
                        } footer: {
                            Text(language.text("The Lock Screen shows the next set and the rest timer, with buttons to log the set or change the rest.",
                                               "Կողպէկրանին երևում են հաջորդ մոտեցումն ու հանգստի ժամանակաչափը՝ մոտեցումը գրանցելու և հանգիստը փոխելու կոճակներով։"))
                        }
                        Section(language.text("Storage", "Պահոց")) {
                            NavigationLink(language.text("Data & backups", "Տվյալներ և պահուստներ")) { BackupView(store: store, language: language) }
                            Label(language.text("On this iPhone, backed up daily", "Այս iPhone-ում՝ ամենօրյա պահուստով"), systemImage: "iphone")
                            Text(language.text("Cloud sync is not enabled.", "Ամպային համաժամացումը միացված չէ։"))
                                .font(.footnote).foregroundStyle(Color.secondaryText)
                        }
                        Section {
                            NavigationLink(language.text("Training preferences", "Մարզման նախընտրություններ")) { TrainingPreferencesView(store: store, language: language) }
                        }
                    }
                    .navigationTitle(language.text("Settings", "Կարգավորումներ")).compactLargeTitle()
                }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .currentWorkoutBar(store.active, model: model, language: language) { openWorkout() }
        .onChange(of: model.request, initial: true) { _, request in
            guard let request else { return }
            model.request = nil
            if store.active != nil || (request == .startOrResume && store.start()) { openWorkout() }
        }
        .sheet(isPresented: $showWorkout) {
            NavigationStack { ActiveWorkoutView(store: store, model: model, language: language) { showWorkout = false } }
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
