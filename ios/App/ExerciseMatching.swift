import SwiftUI
import TrainingCore

/// Exercises that may be known ones under another name, and what each should become. Nothing changes until the choices are applied.
@MainActor
@Observable
final class ExerciseMatchingModel {
    struct Item: Identifiable, Sendable {
        let exercise: ExerciseDefinition
        let workouts: Int
        let matches: [ExerciseMatcher.Match]
        /// Nil keeps the exercise as it is.
        var choice: ExerciseLink?
        var id: String { exercise.id }
    }

    private(set) var items: [Item] = []
    private(set) var isReady = false
    /// The exercise whose match is being searched for.
    var searching: ExerciseDefinition?

    var links: [String: ExerciseLink] { Dictionary(uniqueKeysWithValues: items.compactMap { item in item.choice.map { (item.id, $0) } }) }

    /// Looks up the user's exercises in finished data, or only the new ones of an import.
    func load(from store: WorkoutStore, plan: ImportPlan? = nil) async {
        isReady = false
        let builtIn = store.builtInExercises, aliases = store.aliases, data = store.data
        let result = try? await inBackground { () -> [Item] in
            let builtInIDs = Set(builtIn.map(\.id)), own = data.ownExercises(except: builtInIDs)
            let known = builtInIDs.union(own.map(\.exercise.id))
            let found = plan.map { TrainingData(workouts: $0.newWorkouts).ownExercises(except: known) }
                ?? own.filter { !data.separateExercises.contains($0.exercise.id) }
            let matcher = ExerciseMatcher(candidates: builtIn + own.map(\.exercise), aliases: aliases)
            // Of two similar exercises the one trained less joins the other, never both ways.
            var rank: [String: Int] = [:]
            if plan == nil { for (index, item) in found.enumerated() { rank[item.exercise.id] = index } }
            return found.map { item in
                let matches = matcher.matches(for: item.exercise).filter { (rank[$0.id] ?? -1) < (rank[item.exercise.id] ?? 0) }
                return Item(exercise: item.exercise, workouts: item.workouts, matches: matches, choice: matches.first.flatMap { $0.isLikely ? $0.link : nil })
            }
        }
        guard !Task.isCancelled, let result else { return }
        // Choices already made stay when the data changes.
        let earlier = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0.choice) })
        items = result
        for item in items { choose(earlier[item.id] ?? item.choice, for: item.id) }
        isReady = true
    }

    func choose(_ link: ExerciseLink?, for id: String) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].choice = link
        guard let target = link?.target.id else { return }
        // An exercise that others join stays, and one that joins another cannot be joined.
        for other in items.indices where items[other].id == target || items[other].choice?.target.id == id { items[other].choice = nil }
    }

    func choose(_ target: ExerciseDefinition, for exercise: ExerciseDefinition) {
        choose(ExerciseMatcher.link(exercise, to: target), for: exercise.id)
    }
}

/// One row per exercise with a menu of what it can become. The list around them needs `searchesMatches`.
struct ExerciseMatchRows: View {
    let store: WorkoutStore
    let model: ExerciseMatchingModel
    let language: TrainingLanguage
    /// Offers to leave an exercise out of later searches.
    var keepSeparate: ((ExerciseDefinition) -> Void)?

    var body: some View {
        ForEach(model.items) { item in
            Menu { options(item) } label: { row(item) }
                .buttonStyle(.plain)
                .accessibilityIdentifier("exercise-match")
        }
    }

    private func row(_ item: ExerciseMatchingModel.Item) -> some View {
        AdaptiveRow {
            let picture = item.choice.flatMap { store.profiles[$0.target.id]?.frames.first }
            ExerciseThumbnail(name: picture, side: 44).id(picture)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.exercise.name(language)).font(.subheadline).foregroundStyle(Color.secondaryText)
                if let choice = item.choice {
                    Label(choice.title(language), systemImage: "arrow.turn.down.right").font(.body.weight(.semibold)).foregroundStyle(Color.brand)
                } else {
                    Text(language.text("Stays a separate exercise", "Կմնա առանձին վարժություն")).font(.body.weight(.semibold))
                    if let similar = item.matches.first {
                        Text(language.text("Similar: ", "Նման է՝ ") + similar.link.title(language)).font(.footnote).foregroundStyle(Color.caution)
                    }
                }
                Text(language.workouts(item.workouts)).font(.caption).foregroundStyle(Color.secondaryText)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.up.chevron.down").font(.footnote).foregroundStyle(Color.secondaryText).accessibilityHidden(true)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func options(_ item: ExerciseMatchingModel.Item) -> some View {
        ForEach(item.matches) { match in option(match.link.title(language), isChosen: item.choice == match.link) { model.choose(match.link, for: item.id) } }
        if let choice = item.choice, !item.matches.contains(where: { $0.link == choice }) { option(choice.title(language), isChosen: true) {} }
        Button(language.text("Choose another exercise", "Ընտրել այլ վարժություն"), systemImage: "magnifyingglass") { model.searching = item.exercise }
        Divider()
        option(language.text("Keep separate", "Թողնել առանձին"), isChosen: item.choice == nil) { model.choose(nil, for: item.id) }
        if let keepSeparate {
            Button(language.text("Don't suggest again", "Այլևս չառաջարկել"), systemImage: "eye.slash") { keepSeparate(item.exercise) }
        }
    }

    @ViewBuilder
    private func option(_ title: String, isChosen: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) { if isChosen { Label(title, systemImage: "checkmark") } else { Text(title) } }
    }
}

/// Finds the user's exercises that are known under another name, and merges the chosen ones.
struct DuplicateExercisesView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var model = ExerciseMatchingModel()
    @State private var merged: Int?

    var body: some View {
        List {
            if let merged {
                Section {
                    Label(language.text("Merged: ", "Միավորվեց՝ ") + language.exercises(merged), systemImage: "checkmark.circle.fill").foregroundStyle(Color.success)
                    Button(language.text("Undo", "Հետարկել"), systemImage: "arrow.uturn.backward") { store.undoImport(); self.merged = nil }
                        .accessibilityIdentifier("undo-merge")
                }
            }
            if model.isReady, model.items.isEmpty {
                ContentUnavailableView(language.text("No exercises to merge", "Միավորելու վարժություն չկա"), systemImage: "checkmark.circle",
                                       description: Text(language.text("Your own and imported exercises appear here.", "Այստեղ կհայտնվեն քո ավելացրած և ներմուծած վարժությունները։")))
            } else if model.isReady {
                Section {
                    ExerciseMatchRows(store: store, model: model, language: language) { exercise in
                        merged = nil
                        store.updateData { $0.keepSeparate(exercise.id) }
                    }
                } footer: {
                    Text(language.text("Merging moves all workouts, records and settings to the chosen exercise.", "Միավորելիս բոլոր մարզումները, ռեկորդներն ու կարգավորումները կանցնեն ընտրված վարժությանը։"))
                }
                Section {
                    let links = model.links
                    Button(language.text("Merge ", "Միավորել ") + language.exercises(links.count)) { if store.merge(links) { merged = links.count } }
                        .disabled(links.isEmpty).accessibilityIdentifier("merge-exercises")
                }
            } else { ProgressView().frame(maxWidth: .infinity).listRowBackground(Color.clear) }
        }
        .searchesMatches(of: model, store: store, language: language)
        .motion(Motion.enter, value: merged)
        .sensoryFeedback(.success, trigger: merged) { _, new in new != nil }
        .navigationTitle(language.text("Duplicate exercises", "Կրկնվող վարժություններ")).navigationBarTitleDisplayMode(.inline)
        .task(id: store.data) { await model.load(from: store) }
    }
}

/// Moves one exercise of the user into another, from its own page.
struct MergeExerciseButton: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage
    let done: () -> Void
    @State private var searching: ExerciseDefinition?
    @State private var target: ExerciseLink?

    var body: some View {
        Button(language.text("Merge into another exercise", "Միավորել այլ վարժության հետ"), systemImage: "arrow.triangle.merge") { searching = exercise }
            .accessibilityIdentifier("merge-exercise")
            .exerciseTargetPicker($searching, store: store, language: language) { chosen, exercise in
                target = ExerciseMatcher.link(exercise, to: chosen)
            }
            .confirmationDialog(language.text("Merge into \(target?.title(language) ?? "")?", "Միավորե՞լ «\(target?.title(language) ?? "")» վարժության հետ"),
                                isPresented: Binding(get: { target != nil }, set: { if !$0 { target = nil } }), titleVisibility: .visible, presenting: target) { link in
                Button(language.text("Merge", "Միավորել")) { if store.merge([exercise.id: link]) { done() } }
            } message: { _ in
                Text(language.text("All its workouts, records and settings move there. You can undo this in Data & backups until your data changes again.",
                                   "Բոլոր մարզումները, ռեկորդներն ու կարգավորումները կտեղափոխվեն այնտեղ։ Կարող ես հետարկել «Տվյալներ և պահուստներ» բաժնում, մինչև տվյալները նորից փոխվեն։"))
            }
    }
}

extension View {
    /// Belongs on the whole list. Every row would present its own sheet otherwise.
    func searchesMatches(of model: ExerciseMatchingModel, store: WorkoutStore, language: TrainingLanguage) -> some View {
        exerciseTargetPicker(Binding(get: { model.searching }, set: { model.searching = $0 }), store: store, language: language) { model.choose($0, for: $1) }
    }

    /// Picks the exercise that another one becomes. Exercises that are counted differently are refused with the reason.
    func exerciseTargetPicker(_ source: Binding<ExerciseDefinition?>, store: WorkoutStore, language: TrainingLanguage,
                              choose: @escaping (_ target: ExerciseDefinition, _ source: ExerciseDefinition) -> Void) -> some View {
        modifier(ExerciseTargetPicker(source: source, store: store, language: language, choose: choose))
    }
}

private struct ExerciseTargetPicker: ViewModifier {
    @Binding var source: ExerciseDefinition?
    let store: WorkoutStore
    let language: TrainingLanguage
    let choose: (ExerciseDefinition, ExerciseDefinition) -> Void
    @State private var error: String?
    /// Handed over once the sheet is gone, so that a question can follow.
    @State private var picked: (target: ExerciseDefinition, source: ExerciseDefinition)?

    func body(content: Content) -> some View {
        content.sheet(item: $source) {
            if let picked { choose(picked.target, picked.source) }
            picked = nil
        } content: { exercise in
            ExercisePickerSheet(store: store, language: language, replaced: exercise) { target in
                if exercise.unit.isConvertible(to: target.unit) {
                    picked = (target, exercise)
                    source = nil
                } else {
                    error = language.text("\(target.en) is counted in \(target.unit.label(language)), and \(exercise.en) is not.",
                                          "«\(target.hy)» վարժության չափման միավորն այլ է (\(target.unit.label(language)))։")
                }
            }
            .errorAlert(language.text("The sets don't fit this exercise", "Մոտեցումները չեն համապատասխանում այս վարժությանը"), message: $error)
        }
    }
}

extension ExerciseLink {
    /// The exercise and, when it is not the standard one, the style.
    func title(_ language: TrainingLanguage) -> String { [target.name(language), style.label(language)].compactMap(\.self).joined(separator: " · ") }
}

/// Corrects an exercise of a finished workout, and offers to do the same everywhere when it is one of the user's own.
private struct CorrectsExercise: ViewModifier {
    @Binding var exercise: WorkoutExercise?
    let store: WorkoutStore
    let workoutID: UUID
    let language: TrainingLanguage
    @State private var pending: (exercise: WorkoutExercise, link: ExerciseLink, workouts: Int)?
    @State private var latest: WorkoutExercise?

    func body(content: Content) -> some View {
        content
            .exerciseTargetPicker(Binding(get: { exercise?.definition }, set: { if $0 == nil { exercise = nil } }), store: store, language: language) { target, _ in
                guard let changed = latest else { return }
                let id = changed.definition.id, link = ExerciseMatcher.link(changed.definition, to: target)
                let workouts = store.workouts.count { $0.exercises.contains { $0.definition.id == id } }
                if store.isOwn(id), id != target.id, workouts > 1 { pending = (changed, link, workouts) } else { change(changed, to: link) }
            }
            .onChange(of: exercise) { _, new in if let new { latest = new } }
            .confirmationDialog(pending.map { language.text("Change to \($0.link.title(language))", "Փոխել՝ \($0.link.title(language))") } ?? "",
                                isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), titleVisibility: .visible) {
                if let pending {
                    Button(language.text("In all \(pending.workouts) workouts", "Բոլոր \(pending.workouts) մարզումներում")) { _ = store.merge([pending.exercise.definition.id: pending.link]) }
                    Button(language.text("Only in this workout", "Միայն այս մարզման մեջ")) { change(pending.exercise, to: pending.link) }
                }
            }
    }

    private func change(_ exercise: WorkoutExercise, to link: ExerciseLink) { store.edit(workoutID) { try $0.changeExercise(exercise.id, to: link) } }
}

extension View {
    func correctsExercise(_ exercise: Binding<WorkoutExercise?>, in workoutID: UUID, store: WorkoutStore, language: TrainingLanguage) -> some View {
        modifier(CorrectsExercise(exercise: exercise, store: store, workoutID: workoutID, language: language))
    }
}
