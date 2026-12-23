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
                NavigationLink(language.text("Training preferences", "Մարզման նախընտրություններ")) {
                    TrainingPreferencesView(store: store, language: language)
                }
                Text(language.text("Routines use straight sets. Set up your training preferences to personalize them.", "Ծրագրերն օգտագործում են առանձին մոտեցումներ։ Անհատականացնելու համար լրացրու մարզման նախընտրությունները։"))
                    .font(.caption).foregroundStyle(Color.secondaryText)
            }
            ForEach(model.routines) { routine in
                DisclosureGroup {
                    ForEach(Array(routine.plan.items.enumerated()), id: \.offset) { _, item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(store.exercise(item.id)?.name(language) ?? item.id).font(.headline)
                            Text(language.target(sets: item.sets, low: item.low, high: item.high) + " " + (store.exercise(item.id)?.unit.label(language) ?? ""))
                            Text(language.text("Rest", "Հանգիստ") + ": " + language.seconds(item.rest) + (item.rir.map { " · RIR \($0)" } ?? ""))
                                .font(.caption).foregroundStyle(Color.secondaryText)
                        }
                    }
                    Button(store.active == nil ? language.text("Start workout", "Սկսել մարզումը") : language.text("Resume workout", "Շարունակել մարզումը")) {
                        if store.active != nil { resume(); return }
                        Task {
                            starting = true
                            defer { starting = false }
                            await model.refresh(store.data)
                            guard let current = model.routines.first(where: { $0.id == routine.id }) else { return }
                            if store.start(current.plan, routineID: current.id) { resume() }
                        }
                    }.disabled(starting || routine.plan.items.isEmpty)
                } label: {
                    VStack(alignment: .leading) {
                        Text(routine.name(language))
                        Text("≈ " + language.minutes(routine.plan.minutes)).font(.caption).foregroundStyle(Color.secondaryText)
                    }
                }
            }
            if let error = model.error { Text(error).foregroundStyle(.red) }
        }
        .navigationTitle(language.text("Routines", "Մարզման ծրագրեր")).compactLargeTitle()
        .task(id: Request(data: store.data, isActive: scenePhase == .active)) {
            if scenePhase == .active { await model.refresh(store.data) }
        }
    }
}
