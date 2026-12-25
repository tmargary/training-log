import SwiftUI
import TrainingCore

/// The running workout: a strip of exercises, the selected one below it and the rest timer.
@MainActor
struct ActiveWorkoutView: View {
    @Bindable var store: WorkoutStore
    let model: WorkoutSessionModel
    let language: TrainingLanguage
    let close: () -> Void
    @State private var selected: UUID?
    @State private var picker: Picker?
    /// Applied once the picker is gone, so that a question can follow.
    @State private var picked: (purpose: Picker, exercise: ExerciseDefinition)?
    /// A change of an exercise that already has finished sets.
    @State private var change: Change?
    @State private var arranging = false
    /// The exchange also applies to later routines.
    @State private var replacesAlways = false
    @State private var confirming = false
    @State private var discarding = false
    @State private var editingVitals = false
    @State private var editingNote = false
    @State private var completedWorkoutID: UUID?
    @State private var keepsOpen = false
    @State private var isTimerCollapsed = false
    @AppStorage(WorkoutPreference.keepsScreenOn) private var keepsScreenOn = true
    private var timer: RestTimerController { model.timer }

    /// What the exercise picker is open for.
    private enum Picker: Identifiable {
        case add, replace(UUID)
        var id: String { if case .replace(let id) = self { id.uuidString } else { "add" } }
    }

    private struct Change {
        let old: WorkoutExercise
        let new: ExerciseDefinition
    }

    var body: some View {
        if let completedWorkoutID, let workout = store.completed.first(where: { $0.id == completedWorkoutID }) {
            WorkoutCompletionView(store: store, workout: workout, language: language, done: close)
        } else {
            logger
        }
    }

    private var logger: some View {
        Group {
            if let session = store.active {
                if let exercise = session.exercises.first(where: { $0.id == selected }) ?? session.exercises.first {
                    WorkoutExercisePage(store: store, model: model, session: session, exercise: exercise, language: language, isTimerCollapsed: $isTimerCollapsed,
                                        replace: { replacesAlways = false; picker = .replace(exercise.id) }, arrange: { arranging = true }, advance: advance) { staleSection(session) }
                        .id(exercise.id).transition(.opacity)
                        .safeAreaBar(edge: .top) {
                            ExerciseStrip(exercises: session.exercises, profiles: store.profiles, selected: exercise.id, language: language,
                                          select: { selected = $0 }, add: { picker = .add }, arrange: { arranging = true }) { id, target in
                                store.change { try $0.moveExercise(id, to: target) }
                            }
                        }
                } else { emptyWorkout(session) }
            }
        }
        .motion(Motion.enter, value: selected)
        // Only the button puts the workout away. Scrolling back to the top often ended in a swipe that closed it.
        .interactiveDismissDisabled()
        .safeAreaInset(edge: .bottom) { RestTimerBar(timer: timer, language: language, isCollapsed: $isTimerCollapsed) }
        .navigationTitle(language.text("Workout", "Մարզում"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .navigationDestination(isPresented: $editingNote) {
            if let id = store.active?.id { WorkoutNoteEditor(store: store, workoutID: id, language: language) }
        }
        .sheet(item: $picker) {
            if let picked { choose(picked.exercise, for: picked.purpose) }
            picked = nil
        } content: { purpose in
            ExercisePickerSheet(store: store, language: language, replaced: exercise(of: purpose)?.definition) { picked = (purpose, $0); picker = nil }
                .safeAreaInset(edge: .bottom) { if exercise(of: purpose).map(isPlanned) == true { alwaysToggle } }
        }
        .sheet(isPresented: $arranging) {
            if let session = store.active { ArrangeExercisesSheet(store: store, exercises: session.exercises, language: language) }
        }
        .sheet(isPresented: $editingVitals) {
            if let session = store.active {
                WorkoutVitalsForm(workout: session, language: language) { weight, sleep in
                    store.capturingError { store.change { try $0.updateVitals(bodyWeightKg: weight, sleepHours: sleep) } }
                }
            }
        }
        .sensoryFeedback(.success, trigger: store.active?.loggedSets ?? 0) { old, new in new > old }
        .keepsScreenOn(keepsScreenOn)
        .onAppear { timer.attach(to: store.active) }
        .onChange(of: store.active) { _, session in timer.attach(to: session) }
        // Follows the workout: opens on the next set, and moves on when an exercise is done here or from the Lock Screen.
        .onChange(of: model.nextSet?.exercise.id, initial: true) { _, id in if let id { selected = id } }
        .confirmationDialog(language.text("Discard this workout and its sets?", "Չեղարկե՞լ այս մարզումն ու մոտեցումները"), isPresented: $discarding, titleVisibility: .visible) {
            Button(language.text("Discard workout", "Չեղարկել մարզումը"), role: .destructive) {
                if let id = store.active?.id { store.delete(id); if store.active == nil { timer.cancel(); close() } }
            }
        }
        .confirmationDialog(change.map { language.text("Change to \($0.new.name(language))", "Փոխել՝ \($0.new.name(language))") } ?? "",
                            isPresented: Binding(get: { change != nil }, set: { if !$0 { change = nil } }), titleVisibility: .visible) {
            if let change {
                Button(language.text("Switch now, keep finished sets", "Փոխել հիմա, կատարվածը թողնել")) { replace(change.old, with: change.new) }
                if change.old.definition.unit.isConvertible(to: change.new.unit) {
                    Button(language.text("Move finished sets too", "Տեղափոխել նաև կատարվածը")) {
                        let link = ExerciseMatcher.link(change.old.definition, to: change.new)
                        store.change { try $0.changeExercise(change.old.id, to: link) }
                    }
                }
            }
        } message: {
            if let change {
                Text(language.text("\(language.sets(change.old.sets.count(where: \.isLogged))) finished as \(change.old.definition.name(language)).",
                                   "Կատարված է \(language.sets(change.old.sets.count(where: \.isLogged)))՝ \(change.old.definition.name(language))։"))
            }
        }
        .errorAlert(language.text("Could not save", "Չհաջողվեց պահպանել"), message: $store.errorMessage)
        .confirmationDialog(language.text("Finish this workout?", "Ավարտե՞լ մարզումը"), isPresented: $confirming, titleVisibility: .visible) {
            Button(language.text("Finish", "Ավարտել")) { finish() }.accessibilityIdentifier("finish-confirm")
            Button(language.text("Cancel", "Չեղարկել"), role: .cancel) {}
        } message: {
            if let session = store.active, session.loggedSets < session.totalSets {
                Text(language.text("\(session.loggedSets) of \(session.totalSets) sets are logged. The others will not count.",
                                   "Գրանցված է \(session.loggedSets)/\(session.totalSets) մոտեցում։ Մյուսները չեն հաշվվի։"))
            } else {
                Text(language.text("Logged sets will be saved in history.", "Գրանցված մոտեցումները կպահպանվեն պատմության մեջ։"))
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button(language.text("Minimize", "Փոքրացնել"), systemImage: "chevron.down", action: close).labelStyle(.iconOnly)
                .accessibilityIdentifier("minimize-workout")
        }
        if let session = store.active {
            ToolbarItem(placement: .principal) { WorkoutTitle(session: session, language: language) }
            ToolbarSpacer(.fixed, placement: .topBarLeading)
            ToolbarItem(placement: .topBarLeading) {
                OptionsPopover(title: language.text("Workout options", "Մարզման ընտրանքներ"), options: options(for: session))
                    .accessibilityIdentifier("workout-options")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(language.text("Finish", "Ավարտել")) { confirming = true }
                    .disabled(session.loggedSets == 0).accessibilityIdentifier("finish-workout")
            }
        }
    }

    private func options(for session: WorkoutSession) -> [PopoverOption] {
        [
            PopoverOption(id: "workout-vitals", title: language.text("Body weight · sleep", "Մարմնի քաշ · քուն"), detail: session.vitalsSummary(language),
                          symbol: "scalemass") { editingVitals = true },
            PopoverOption(id: "workout-note", title: language.text("Workout notes", "Մարզման նշումներ"), symbol: "note.text") { editingNote = true },
            PopoverOption(id: "arrange-exercises", title: language.text("Reorder exercises", "Դասավորել վարժությունները"), symbol: "arrow.up.arrow.down",
                          isEnabled: session.exercises.count > 1) { arranging = true },
            PopoverOption(id: "discard-workout", title: language.text("Discard workout", "Չեղարկել մարզումը"), symbol: "trash", role: .destructive) { discarding = true }
        ]
    }

    private func emptyWorkout(_ session: WorkoutSession) -> some View {
        ContentUnavailableView {
            Label(language.text("What are you training?", "Ի՞նչ ես մարզելու"), systemImage: "dumbbell")
        } description: {
            Text(language.text("Add the first exercise to begin.", "Սկսելու համար ավելացրու առաջին վարժությունը։"))
        } actions: {
            Button { picker = .add } label: {
                Label(language.text("Add exercise", "Ավելացնել վարժություն"), systemImage: "plus").font(.headline).padding(.horizontal, 12).padding(.vertical, 8)
            }.buttonStyle(.glassProminent).tint(.prominentFill).accessibilityIdentifier("add-exercise")
        }
    }

    @ViewBuilder
    private func staleSection(_ session: WorkoutSession) -> some View {
        if session.isStale() && !keepsOpen {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Label(language.text("This workout was left open", "Այս մարզումը բաց է մնացել"), systemImage: "clock.badge.exclamationmark").font(.headline)
                    Text(language.text("Last activity: ", "Վերջին գործողությունը՝ ") + session.lastActivity.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened, locale: language.locale))).font(.subheadline)
                }
                if session.loggedSets > 0 {
                    Button(language.text("Finish at last activity", "Ավարտել վերջին գործողության պահով")) { finish(at: session.lastActivity) }
                        .accessibilityIdentifier("finish-stale")
                }
                Button(language.text("Keep going", "Շարունակել")) { keepsOpen = true }
            }
        }
    }

    private func choose(_ exercise: ExerciseDefinition, for purpose: Picker) {
        guard let old = self.exercise(of: purpose) else {
            if store.change({ try $0.addExercise(exercise) }) { selected = store.active?.exercises.last?.id }
            return
        }
        if old.sets.contains(where: \.isLogged) { change = Change(old: old, new: exercise) } else { replace(old, with: exercise) }
    }

    /// Finished sets stay with the old exercise, and the new one follows it.
    private func replace(_ old: WorkoutExercise, with exercise: ExerciseDefinition) {
        let isPlanned = isPlanned(old)
        var added: UUID?
        guard store.change({ added = try $0.replaceExercise(old.id, with: exercise) }) else { return }
        if replacesAlways, isPlanned { store.updateData { $0.replaceAlways(old.definition.id, with: exercise.id) } }
        selected = added
    }

    /// The exercise the picker replaces, or nil when it adds one.
    private func exercise(of purpose: Picker) -> WorkoutExercise? {
        guard case .replace(let id) = purpose else { return nil }
        return store.active?.exercises.first { $0.id == id }
    }

    /// Only exercises of a routine can be exchanged for good.
    private func isPlanned(_ exercise: WorkoutExercise) -> Bool { store.active?.routineID != nil && exercise.prescription != nil }

    private var alwaysToggle: some View {
        Toggle(language.text("Also in later routines", "Նաև հաջորդ պատրաստի մարզումներում"), isOn: $replacesAlways)
            .padding(.horizontal, 20).padding(.vertical, 12).background(.bar).accessibilityIdentifier("replace-always")
    }

    private func advance() {
        if let next = model.nextSet { selected = next.exercise.id } else { confirming = true }
    }

    private func finish(at date: Date = Date()) {
        if let id = store.finishActiveWorkout(at: date) { timer.cancel(); completedWorkoutID = id }
    }
}

/// Running time and totals in the navigation bar.
private struct WorkoutTitle: View {
    let session: WorkoutSession
    let language: TrainingLanguage

    var body: some View {
        let volume = WorkoutLogging().volume(session)
        VStack(spacing: 0) {
            WorkoutClock(start: session.startedAt).font(.headline)
            Text(["\(session.loggedSets)/\(session.totalSets) \(language.text("sets", "մոտեցում"))", volume > 0 ? language.kilograms(volume, digits: 0) : nil]
                .compactMap { $0 }.joined(separator: " · "))
                .font(.caption).foregroundStyle(Color.secondaryText).lineLimit(1).rollingNumber(Double(session.loggedSets))
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("workout-totals")
    }
}
