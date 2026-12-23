import SwiftUI
import TrainingCore

@MainActor
final class RoutineLibraryModel: ObservableObject {
    @Published private(set) var routines: [WorkoutRoutine] = []
    @Published private(set) var error: String?
    private let provider: any WorkoutRoutineProviding
    init(provider: any WorkoutRoutineProviding = SharedWorkoutRoutines()) { self.provider = provider }
    func refresh(_ data: TrainingData) {
        do { routines = try provider.routines(data: data, now: Date()); error = nil }
        catch { routines = []; self.error = error.localizedDescription }
    }
}

@MainActor
struct LibraryView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    let resume: () -> Void
    @State private var pane = 0
    var body: some View {
        VStack(spacing: 0) {
            Picker(language.text("Library", "Գրադարան"), selection: $pane) {
                Text(language.text("Exercises", "Վարժություններ")).tag(0)
                Text(language.text("Routines", "Մարզման ծրագրեր")).tag(1)
            }.pickerStyle(.segmented).padding()
            if pane == 0 { ExerciseLibraryView(store: store, language: language) }
            else { RoutineLibraryView(store: store, language: language, resume: resume) }
        }
    }
}

@MainActor
struct RoutineLibraryView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    let resume: () -> Void
    @StateObject private var model = RoutineLibraryModel()
    @Environment(\.scenePhase) private var scenePhase
    var body: some View {
        List {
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
                            Text(store.catalog.first { $0.id == item.id }?.name(language) ?? item.id).font(.headline)
                            Text("\(item.sets) × \(item.low.formatted())–\(item.high.formatted()) " + (store.catalog.first { $0.id == item.id }?.unit.label(language) ?? ""))
                            Text(language.text("Rest", "Հանգիստ") + ": \(item.rest) s" + (item.rir.map { " · RIR \($0)" } ?? ""))
                                .font(.caption).foregroundStyle(Color.secondaryText)
                        }
                    }
                    Button(store.active == nil ? language.text("Start workout", "Սկսել մարզումը") : language.text("Resume workout", "Շարունակել մարզումը")) {
                        if store.active != nil { resume(); return }
                        model.refresh(store.data)
                        guard let current = model.routines.first(where: { $0.id == routine.id }) else { return }
                        if store.start(current.plan, routineID: current.id) { resume() }
                    }.disabled(routine.plan.items.isEmpty)
                } label: {
                    VStack(alignment: .leading) {
                        Text(routine.name(language))
                        Text("≈ \(routine.plan.minutes) min").font(.caption).foregroundStyle(Color.secondaryText)
                    }
                }
            }
            if let error = model.error { Text(error).foregroundStyle(.red) }
        }
        .navigationTitle(language.text("Routines", "Մարզման ծրագրեր"))
        .onAppear { model.refresh(store.data) }
        .onChange(of: store.data) { model.refresh(store.data) }
        .onChange(of: scenePhase) { if scenePhase == .active { model.refresh(store.data) } }
    }
}
