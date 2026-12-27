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

/// Exercises and routines on one page. The title, the search, the buttons and the switch belong to both, so nothing
/// but the list below the switch changes with it.
@MainActor
struct LibraryView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    let resume: () -> Void
    @State private var pane = Pane.exercises
    @State private var filter = ExerciseFilter()
    @State private var routines = RoutineLibraryModel()
    @State private var adding = false
    @State private var findingDuplicates = false
    @State private var classifying = false
    @State private var destination: TrainingDestination?
    @State private var openedRoutine: String?
    @Namespace private var zoom
    @Environment(\.scenePhase) private var scenePhase

    private enum Pane { case exercises, routines }
    private struct Request: Equatable {
        let data: TrainingData
        let isActive: Bool
    }

    var body: some View {
        List {
            // Results of a search are exercises, whichever list was open.
            if filter.query.isEmpty { paneSwitch }
            if pane == .exercises || !filter.query.isEmpty {
                ExerciseLibrarySections(store: store, language: language, filter: $filter, zoom: zoom)
            } else {
                RoutineLibrarySections(store: store, language: language, model: routines, open: { openedRoutine = $0 }, resume: resume)
            }
        }
        .searchable(text: $filter.query, prompt: language.text("Search exercises", "Որոնել վարժություններ"))
        .navigationTitle(language.text("Library", "Գրադարան")).compactLargeTitle()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(language.text("Add exercise", "Ավելացնել վարժություն"), systemImage: "plus") { adding = true }
            }
            ToolbarItem(placement: .secondaryAction) {
                Button(language.text("Duplicate exercises", "Կրկնվող վարժություններ"), systemImage: "arrow.triangle.merge") { findingDuplicates = true }
            }
            ToolbarItem(placement: .secondaryAction) {
                Button(language.text("Exercises without muscles", "Վարժություններ առանց մկանների"), systemImage: "figure.arms.open") { classifying = true }
            }
            ToolbarItem(placement: .secondaryAction) {
                ExportLink(title: language.text("Export exercise list", "Արտահանել վարժությունների ցանկը"), file: .exerciseList(store))
            }
        }
        .navigationDestination(isPresented: $findingDuplicates) { DuplicateExercisesView(store: store, language: language) }
        .navigationDestination(isPresented: $classifying) { UnclassifiedExercisesView(store: store, language: language) }
        .navigationDestination(item: $openedRoutine) { RoutineView(store: store, language: language, model: routines, id: $0, resume: resume) }
        .opensTraining($destination, store: store, language: language)
        .sheet(isPresented: $adding) { ExerciseEditor(store: store, exercise: nil, language: language) { destination = .exercise($0) } }
        // The routines are ready before the switch is tapped.
        .task(id: Request(data: store.data, isActive: scenePhase == .active)) {
            if scenePhase == .active { await routines.refresh(store.data) }
        }
    }

    private var paneSwitch: some View {
        Section {
            Picker(language.text("Library", "Գրադարան"), selection: $pane) {
                Text(language.text("Exercises", "Վարժություններ")).tag(Pane.exercises)
                Text(language.text("Routines", "Մարզման ծրագրեր")).tag(Pane.routines)
            }
            .pickerStyle(.segmented)
            .listRowBackground(Color.clear).listRowInsets(EdgeInsets())
        }
    }
}

/// The routines made for the user, one row each, told apart by the pictures of their exercises.
@MainActor
private struct RoutineLibrarySections: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    let model: RoutineLibraryModel
    let open: (String) -> Void
    let resume: () -> Void

    var body: some View {
        if let error = model.error { Text(error).foregroundStyle(.red) }
        if !model.routines.isEmpty {
            Section { ForEach(model.routines) { row($0) } }
        }
        // What the routines are made from. It comes first only while there are none.
        Section {
            NavigationLink { TrainingPreferencesView(store: store, language: language) } label: {
                IconLabel(language.text("Training preferences", "Մարզման նախընտրություններ"), systemImage: "slider.horizontal.3")
            }
        } footer: {
            Text(store.data.hasTrainingPreferences
                ? language.text("Your routines are made from these.", "Քո ծրագրերը կազմվում են ըստ սրանց։")
                : language.text("Save your training preferences to get routines made for you.", "Պահպանիր մարզման նախընտրություններդ՝ քեզ հարմար ծրագրեր ստանալու համար։"))
        }
    }

    private func row(_ routine: WorkoutRoutine) -> some View {
        HStack(spacing: 12) {
            Button { open(routine.id) } label: {
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(routine.name(language)).font(.headline)
                        PlanFacts(plan: routine.plan, language: language)
                    }
                    pictures(routine.plan)
                }
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityHint(language.text("Shows the exercises", "Ցուցադրում է վարժությունները")).accessibilityIdentifier("open-routine")
            // A running workout is resumed from the bar below.
            if store.active == nil {
                StartRoutineButton(store: store, language: language, model: model, routine: routine, resume: resume) {
                    Image(systemName: "play.fill").font(.body.weight(.semibold)).foregroundStyle(.white)
                        .frame(width: 44, height: 44).background(Color.prominentFill, in: Circle()).contentShape(Circle())
                }.buttonStyle(.plain)
            }
        }.padding(.vertical, 6)
    }

    /// The first exercises, and how many more there are.
    private func pictures(_ plan: WorkoutPlan) -> some View {
        let shown = plan.items.count > 6 ? 5 : 6
        return HStack(spacing: 5) {
            ForEach(plan.items.prefix(shown)) { ExerciseThumbnail(name: store.profile(for: $0.id)?.frames.first, side: 34) }
            if plan.items.count > shown {
                Text("+\(plan.items.count - shown)").font(.caption.weight(.semibold)).foregroundStyle(Color.secondaryText).fixedSize()
            }
        }.accessibilityHidden(true)
    }
}

/// One routine: what it trains, a button to start it and its exercises.
@MainActor
private struct RoutineView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    let model: RoutineLibraryModel
    let id: String
    let resume: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            if let routine = model.routines.first(where: { $0.id == id }) {
                let focus = store.focus(of: routine.plan)
                Section {
                    AdaptiveRow {
                        VStack(alignment: .leading, spacing: 4) {
                            if !focus.isEmpty { Text(focus.focus(language) ?? focus.title(language)).font(.headline) }
                            PlanFacts(plan: routine.plan, language: language)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        if !focus.isEmpty { BodyThumbnail(roles: focus.roles, width: 104, language: language) }
                    }
                }
                if store.active == nil {
                    Section {
                        StartRoutineButton(store: store, language: language, model: model, routine: routine, resume: { dismiss(); resume() }) {
                            WideButtonLabel(title: language.text("Start workout", "Սկսել մարզումը"), systemImage: "play.fill")
                        }
                        .buttonStyle(.borderedProminent).tint(.prominentFill)
                        .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                    }
                }
                Section(language.text("Exercises", "Վարժություններ")) {
                    ForEach(routine.plan.items) { PlannedExerciseRow(store: store, item: $0, language: language) }
                }
            }
        }
        .navigationTitle(model.routines.first { $0.id == id }?.name(language) ?? "").navigationBarTitleDisplayMode(.inline)
    }
}

/// Starts a routine. Its look comes from outside: a round button in the list, a wide one on the routine's page.
@MainActor
private struct StartRoutineButton<Content: View>: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    let model: RoutineLibraryModel
    let routine: WorkoutRoutine
    let resume: () -> Void
    @ViewBuilder let label: Content
    @State private var isStarting = false

    var body: some View {
        Button(action: start) { label }
            .disabled(isStarting || routine.plan.items.isEmpty)
            .accessibilityLabel(language.text("Start workout", "Սկսել մարզումը") + ", " + routine.name(language))
            .accessibilityIdentifier("start-routine")
    }

    /// Calculates the routine again, so its weights match the latest data.
    private func start() {
        isStarting = true
        Task {
            defer { isStarting = false }
            await model.refresh(store.data)
            guard let current = model.routines.first(where: { $0.id == routine.id }) else { return }
            if store.start(current.plan, routineID: current.id) { resume() }
        }
    }
}
