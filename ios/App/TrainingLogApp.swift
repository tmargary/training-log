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
        .environment(\.locale, Locale(identifier: language.rawValue))
    }

    private func openStore() {
        do {
            store = try WorkoutStore(repository: LocalWorkoutRepository(), catalog: WorkoutStore.bundledCatalog())
            startupError = nil
        } catch { startupError = error.localizedDescription }
    }
}

@MainActor
struct RootView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    @Binding var languageCode: String
    @State private var tab = 0
    @State private var showWorkout = false

    var body: some View {
        TabView(selection: $tab) {
            Tab(language.text("Today", "Այսօր"), systemImage: "figure.strengthtraining.traditional", value: 0) {
                NavigationStack {
                    TodayView(store: store, language: language) {
                        if store.start() { showWorkout = true }
                    }
                }
            }
            Tab(language.text("History", "Պատմություն"), systemImage: "calendar", value: 1) {
                NavigationStack { HistoryView(store: store, language: language) }
            }
            Tab(language.text("Exercises", "Վարժություններ"), systemImage: "dumbbell", value: 2) {
                NavigationStack { ExerciseLibraryView(store: store, language: language) }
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
                                        Text(option == .en ? "English" : "Հայերեն")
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
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        Section {
                            NavigationLink(language.text("Training preferences", "Մարզման նախընտրություններ")) { TrainingPreferencesView(store: store, language: language) }
                            NavigationLink(language.text("Nutrition", "Սնունդ")) { NutritionView(store: store, language: language) }
                        }
                    }
                    .navigationTitle(language.text("Settings", "Կարգավորումներ"))
                }
            }
        }
        .tint(.primary)
        .sheet(isPresented: $showWorkout) {
            NavigationStack { ActiveWorkoutView(store: store, language: language) { showWorkout = false } }
        }
        .alert(language.text("Could not complete", "Չհաջողվեց ավարտել"), isPresented: Binding(
            get: { store.errorMessage != nil && !showWorkout }, set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { store.errorMessage = nil }
        } message: { Text(store.errorMessage ?? "") }
    }
}

@MainActor
struct TodayView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    let start: () -> Void

    var body: some View {
        let summary = WorkoutSummary(sessions: store.workouts)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Label(language.text("Your training", "Քո մարզումները"), systemImage: "figure.strengthtraining.traditional")
                        .font(.headline).foregroundStyle(.secondary)
                    Text(store.active == nil ? language.text("Ready to train?", "Պատրա՞ստ ես մարզվել") : language.text("Workout in progress", "Ընթացիկ մարզում"))
                        .font(.largeTitle.bold())
                    if let active = store.active {
                        Text("\(active.loggedSets) " + language.text("sets logged", "գրանցված մոտեցում"))
                            .foregroundStyle(.secondary)
                    }
                    Button(action: start) {
                        Label(store.active == nil ? language.text("Start workout", "Սկսել մարզումը") : language.text("Resume workout", "Շարունակել մարզումը"), systemImage: "play.fill")
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.mint)
                    .accessibilityIdentifier("start-workout")
                    if store.active == nil {
                        NavigationLink {
                            PlanningView(store: store, language: language, started: start)
                        } label: {
                            Label(language.text("Suggest a workout", "Առաջարկել մարզում"), systemImage: "sparkles")
                                .frame(maxWidth: .infinity).padding(.vertical, 8)
                        }.buttonStyle(.glass).accessibilityIdentifier("suggest-workout")
                    }
                }
                .padding(22)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28))
                VStack(alignment: .leading, spacing: 16) {
                    Text(language.text("Past 7 days", "Վերջին 7 օրը")).font(.headline)
                    HStack {
                        metric(summary.completed, language.text("Workouts", "Մարզումներ"))
                        Divider()
                        metric(summary.loggedSets, language.text("Sets", "Մոտեցումներ"))
                    }
                }
                .padding(22)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))
            }.padding(20)
        }
        .navigationTitle(language.text("Training Log", "Մարզման օրագիր"))
    }

    private func metric(_ value: Int, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(value, format: .number).font(.system(.largeTitle, design: .rounded).bold()).monospacedDigit()
            Text(label).font(.subheadline).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
