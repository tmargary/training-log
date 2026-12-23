import SwiftUI
import TrainingCore

@MainActor
@Observable
final class RoutineLibraryModel {
    private(set) var routines: [WorkoutRoutine] = []
    private(set) var error: String?
    private let provider: any WorkoutRoutineProviding
    init(provider: any WorkoutRoutineProviding = SharedWorkoutRoutines()) { self.provider = provider }
    func refresh(_ data: TrainingData) async {
        let provider = provider
        do {
            let result = try await inBackground { try provider.routines(data: data, now: Date()) }
            guard !Task.isCancelled else { return }
            routines = result; error = nil
        } catch {
            guard !Task.isCancelled else { return }
            routines = []; self.error = error.userMessage
        }
    }
}

@MainActor
struct LibraryView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    let resume: () -> Void
    @State private var pane = 0
    var body: some View {
        // The switch belongs to the lists, so it scrolls away with them and the title can shrink.
        if pane == 0 { ExerciseLibraryView(store: store, language: language) { paneSwitch } }
        else { RoutineLibraryView(store: store, language: language, resume: resume) { paneSwitch } }
    }

    private var paneSwitch: some View {
        Section {
            Picker(language.text("Library", "Գրադարան"), selection: $pane) {
                Text(language.text("Exercises", "Վարժություններ")).tag(0)
                Text(language.text("Routines", "Մարզման ծրագրեր")).tag(1)
            }
            .pickerStyle(.segmented)
            .listRowBackground(Color.clear).listRowInsets(EdgeInsets())
        }
    }
}

@MainActor
struct RoutineLibraryView<Header: View>: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    let resume: () -> Void
    @ViewBuilder let header: Header
    @State private var model = RoutineLibraryModel()
    @State private var starting = false
    @Environment(\.scenePhase) private var scenePhase

    private struct Request: Equatable {
        let data: TrainingData
        let isActive: Bool
    }

    var body: some View {
        List {
            header
            Section {
                NavigationLink { TrainingPreferencesView(store: store, language: language) } label: {
                    IconLabel(language.text("Training preferences", "Մարզման նախընտրություններ"), systemImage: "slider.horizontal.3")
                }
            } footer: {
                if !store.data.hasTrainingPreferences {
                    Text(language.text("Save your training preferences to get routines made for you.", "Պահպանիր մարզման նախընտրություններդ՝ քեզ հարմար ծրագրեր ստանալու համար։"))
                }
            }
            ForEach(model.routines) { routine in Section { card(routine) } }
            if let error = model.error { Text(error).foregroundStyle(.red) }
        }
        .navigationTitle(language.text("Routines", "Մարզման ծրագրեր")).compactLargeTitle()
        .task(id: Request(data: store.data, isActive: scenePhase == .active)) {
            if scenePhase == .active { await model.refresh(store.data) }
        }
    }

    @ViewBuilder
    private func card(_ routine: WorkoutRoutine) -> some View {
        let focus = store.focus(of: routine.plan)
        AdaptiveRow {
            VStack(alignment: .leading, spacing: 4) {
                Text(routine.name(language)).font(.title3.bold())
                PlanFacts(plan: routine.plan, language: language)
            }.frame(maxWidth: .infinity, alignment: .leading)
            if !focus.isEmpty { MuscleFigures(values: focus.roles, target: 2, language: language, isLabelled: false).frame(width: 104) }
        }.listRowSeparator(.hidden, edges: .bottom)
        DisclosureGroup(language.text("Exercises", "Վարժություններ")) {
            ForEach(routine.plan.items) { PlannedExerciseRow(store: store, item: $0, language: language) }
        }.accessibilityIdentifier("routine-exercises")
        // A running workout is resumed from the bar below.
        if store.active == nil {
            Button { start(routine) } label: {
                WideButtonLabel(title: language.text("Start workout", "Սկսել մարզումը"), systemImage: "play.fill")
            }
            .buttonStyle(.glass).tint(.brand).listRowSeparator(.hidden)
            .disabled(starting || routine.plan.items.isEmpty).accessibilityIdentifier("start-routine")
        }
    }

    /// Calculates the routine again, so its weights match the latest data.
    private func start(_ routine: WorkoutRoutine) {
        Task {
            starting = true
            defer { starting = false }
            await model.refresh(store.data)
            guard let current = model.routines.first(where: { $0.id == routine.id }) else { return }
            if store.start(current.plan, routineID: current.id) { resume() }
        }
    }
}
