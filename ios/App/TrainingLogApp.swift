import SwiftUI
import TrainingCore

@main
struct TrainingLogApp: App {
    var body: some Scene {
        WindowGroup { StartupView() }
    }
}

@MainActor
struct StartupView: View {
    @State private var store: WorkoutStore?
    @State private var startupError: String?
    @AppStorage("training.language") private var languageCode = "en"
    private var language: TrainingLanguage { TrainingLanguage(rawValue: languageCode) ?? .en }

    var body: some View {
        Group {
            if let store {
                RootView(store: store, language: language, languageCode: $languageCode)
            } else if let startupError {
                ContentUnavailableView {
                    Label(language.text("Cannot open training data", "Չհաջողվեց բացել մարզումների տվյալները"), systemImage: "exclamationmark.icloud")
                } description: {
                    Text(startupError)
                } actions: {
                    Button(language.text("Try again", "Կրկին փորձել"), action: openStore)
                }
            } else {
                ProgressView(language.text("Loading", "Բեռնվում է"))
            }
        }
        .task { if store == nil { openStore() } }
        .environment(\.locale, language.locale)
        .tint(.brand)
    }

    private func openStore() {
        do {
            let opened = try WorkoutStore(repository: LocalWorkoutRepository(), catalog: WorkoutStore.bundledCatalog())
            #if DEBUG
            try seedUITestStore(opened)
            #endif
            store = opened
            startupError = nil
        } catch { startupError = error.userMessage }
    }

    #if DEBUG
    /// Loads sample data only into an empty, isolated UI-test store. Never touches the real store.
    private func seedUITestStore(_ store: WorkoutStore) throws {
        let process = ProcessInfo.processInfo
        guard let index = process.arguments.firstIndex(of: "-ui-test-store-id"),
              process.arguments.indices.contains(index + 1), UUID(uuidString: process.arguments[index + 1]) != nil,
              let seed = process.environment["UI_TEST_SEED"], store.data == TrainingData() else { return }
        guard store.importData(try store.previewImport(Data(seed.utf8))) else { throw CocoaError(.coderInvalidValue) }
    }
    #endif
}

@MainActor
struct RootView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @Binding var languageCode: String
    @State private var tab = 0
    @State private var showWorkout = false
    @Namespace private var zoom
    private static let workoutCard = "workout-card"

    var body: some View {
        TabView(selection: $tab) {
            Tab(language.text("Today", "Այսօր"), systemImage: "figure.strengthtraining.traditional", value: 0) {
                NavigationStack {
                    TodayView(store: store, language: language, isCovered: showWorkout, cardID: Self.workoutCard, zoom: zoom) {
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
                        Section(language.text("Storage", "Պահոց")) {
                            NavigationLink(language.text("Data & backups", "Տվյալներ և պահուստներ")) { BackupView(store: store, language: language) }
                            Label(language.text("On this iPhone", "Այս iPhone-ում"), systemImage: "iphone")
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
        .sheet(isPresented: $showWorkout) {
            NavigationStack { ActiveWorkoutView(store: store, language: language) { showWorkout = false } }
                .zoomDestination(Self.workoutCard, in: tab == 0 ? zoom : nil)
        }
        .alert(language.text("Could not complete", "Չհաջողվեց ավարտել"), isPresented: Binding(
            get: { store.errorMessage != nil && !showWorkout }, set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { store.errorMessage = nil }
        } message: { Text(store.errorMessage ?? "") }
    }
}
