import Accessibility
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
    /// Whether the exercise opened last comes after the one before it. Its sets slide in from that side.
    @State private var movesForward = true
    /// The exercise whose technique and history are open.
    @State private var info: WorkoutExercise?
    @Namespace private var zoom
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
    /// The workout as it was when it was finished. Its page stays until something has covered it.
    @State private var finished: WorkoutSession?
    /// The ring of the finished workout, while it is being shown.
    @State private var finishMoment: FinishMoment.Content?
    @State private var keepsOpen = false
    @State private var isTimerCollapsed = false
    /// The exercise that follows the one just finished, while it is being shown.
    @State private var upNext: NextExerciseMoment.Content?
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @AppStorage(WorkoutPreference.keepsScreenOn) private var keepsScreenOn = true
    private var timer: RestTimerController { model.timer }

    /// What the exercise picker is open for.
    private enum Picker: Identifiable {
        case add, replace(UUID)
        var id: String { if case .replace(let id) = self { id.uuidString } else { "add" } }
    }

    /// Finishing an exercise out of order can leave the next one as it was, so both are watched.
    /// Counts workouts that began as this page opened.
    @State private var starts = 0

    /// Every way of starting a workout opens this page, so the start is marked here.
    private func celebrateStart() {
        guard let session = store.active, session.loggedSets == 0, Date().timeIntervalSince(session.startedAt) < 2 else { return }
        starts += 1
        SoundEffect.workoutStarted.play()
    }

    private struct Turn: Equatable {
        let next: UUID?
        let done: Set<UUID>
    }

    private var turn: Turn { Turn(next: model.nextSet?.exercise.id, done: Set(store.active?.exercises.filter(\.isComplete).map(\.id) ?? [])) }

    private struct Change {
        let old: WorkoutExercise
        let new: ExerciseDefinition
    }

    var body: some View {
        ZStack {
            if let completedWorkoutID, let workout = store.completed.first(where: { $0.id == completedWorkoutID }) {
                WorkoutCompletionView(store: store, workout: workout, isCovered: finishMoment != nil, language: language, done: close).transition(.opacity)
            } else {
                logger.transition(.opacity)
            }
        }
        .overlay {
            if let finishMoment, let seconds = FinishMoment.usualSeconds {
                FinishMoment(content: finishMoment, seconds: seconds, language: language) {
                    showSummary()
                    self.finishMoment = nil
                }.transition(.opacity)
            }
        }
    }

    /// The running workout, or the one that was just finished.
    private var shown: WorkoutSession? { store.active ?? finished }
    private var isFinishing: Bool { finishMoment != nil || completedWorkoutID != nil }

    private var logger: some View {
        Group {
            if let session = shown {
                if let exercise = session.exercises.first(where: { $0.id == selected }) ?? session.exercises.first {
                    WorkoutExercisePage(store: store, model: model, session: session, exercise: exercise, language: language, isTimerCollapsed: $isTimerCollapsed,
                                        replace: { replacesAlways = false; picker = .replace(exercise.id) }, arrange: { arranging = true }, removeExercise: { remove(exercise.id) }, advance: advance) { staleSection(session) }
                        .id(exercise.id)
                        .transition(.asymmetric(insertion: .offset(x: movesForward ? 60 : -60).combined(with: .opacity), removal: .opacity))
                        .safeAreaBar(edge: .top) {
                            ExerciseStrip(exercises: session.exercises, picture: store.picture(of:), selected: exercise.id, language: language,
                                          select: { if $0 == exercise.id { info = exercise } else { open($0) } }, add: { picker = .add }, arrange: { arranging = true }, move: { id, target in
                                store.change { try $0.moveExercise(id, to: target) }
                            }, remove: { remove($0) }, zoom: zoom) { pictureOptions(of: $0, in: session) }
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
            ExercisePickerSheet(store: store, language: language, replaced: exercise(of: purpose)?.definition, suggestsNext: exercise(of: purpose) == nil) { picked = (purpose, $0); picker = nil }
                .safeAreaInset(edge: .bottom) { if exercise(of: purpose).map(isPlanned) == true { alwaysToggle } }
        }
        .sheet(item: $info) { exercise in
            ExerciseInfoSheet(store: store, exercise: exercise.definition, language: language).zoomDestination(exercise.id, in: zoom)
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
        .modifier(WorkoutFeedback(session: store.active))
        .keepsScreenOn(keepsScreenOn)
        .onAppear {
            timer.attach(to: store.active)
            SoundEffect.prepare()
            celebrateStart()
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: starts)
        .onChange(of: store.active) { _, session in timer.attach(to: session) }
        // Follows the workout: opens on the next set, and moves on when an exercise is done here or from the Lock Screen.
        .onChange(of: turn, initial: true) { old, new in
            let finished = new.done.subtracting(old.done).first
            guard let id = new.next, old == new || old.next != id || finished != nil else { return }
            open(id)
            showNext(id, after: finished)
        }
        .overlay {
            if let upNext, let seconds = Self.nextExerciseSeconds {
                NextExerciseMoment(content: upNext, seconds: seconds, language: language) { self.upNext = nil }.id(upNext.id)
            }
        }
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
        if let session = shown {
            // Keeps its place while the ring covers the page. An empty bar would take no space, and the page would move.
            ToolbarItem(placement: .principal) { WorkoutTitle(session: session, language: language).opacity(isFinishing ? 0 : 1) }
        }
        if !isFinishing {
            ToolbarItem(placement: .topBarLeading) {
                Button(language.text("Minimize", "Փոքրացնել"), systemImage: "chevron.down", action: close).labelStyle(.iconOnly)
                    .accessibilityIdentifier("minimize-workout")
            }
        }
        if let session = shown, !isFinishing {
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

    /// For a held picture. Removing asks nothing, here and in the menu beside the name, but says when finished sets go with it.
    private func pictureOptions(of exercise: WorkoutExercise, in session: WorkoutSession) -> [PopoverOption] {
        let logged = exercise.sets.count(where: \.isLogged)
        return [
            PopoverOption(id: "picture-info", title: language.text("Technique and history", "Տեխնիկա և պատմություն"), symbol: "info.circle") { info = exercise },
            PopoverOption(id: "picture-change", title: language.text("Change exercise", "Փոխել վարժությունը"), symbol: "arrow.left.arrow.right") {
                replacesAlways = false
                picker = .replace(exercise.id)
            },
            PopoverOption(id: "picture-arrange", title: language.text("Reorder exercises", "Դասավորել վարժությունները"), symbol: "arrow.up.arrow.down",
                          isEnabled: session.exercises.count > 1) { arranging = true },
            PopoverOption(id: "picture-remove", title: language.text("Remove exercise", "Հեռացնել վարժությունը"),
                          detail: logged == 0 ? nil : language.text("With \(language.sets(logged)) logged", "Գրանցված \(language.sets(logged)) նույնպես"),
                          symbol: "trash", role: .destructive) { remove(exercise.id) }
        ]
    }

    /// Shows the sets of an exercise.
    private func open(_ id: UUID?) {
        let order = store.active?.exercises.map(\.id) ?? []
        if let old = order.firstIndex(where: { $0 == selected }), let new = order.firstIndex(where: { $0 == id }) { movesForward = new >= old }
        selected = id
    }

    /// When the open exercise is removed, the next set opens, or else a neighbour.
    private func remove(_ id: UUID) {
        guard let exercises = store.active?.exercises, let index = exercises.firstIndex(where: { $0.id == id }) else { return }
        let wasOpen = selected == id
        guard store.change({ try $0.removeExercise(id) }), wasOpen, let left = store.active?.exercises, !left.isEmpty else { return }
        open(model.nextSet?.exercise.id ?? left[min(index, left.count - 1)].id)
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
            if store.change({ try $0.addExercise(exercise) }) { open(store.active?.exercises.last?.id) }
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
        open(added)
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

    /// How long the next exercise is shown. UI tests leave it out unless they ask for it, because it covers the page.
    private static let nextExerciseSeconds: Double? = UITestSupport.isActive ? UITestSupport.nextExerciseSeconds : 2.2

    /// Only after a finished exercise, and not within a superset, where the exercises take turns.
    private func showNext(_ id: UUID, after old: UUID?) {
        guard let old, old != id, scenePhase == .active, let next = model.nextSet, let session = store.active,
              let finished = session.exercises.first(where: { $0.id == old }), finished.isComplete,
              finished.groupID == nil || finished.groupID != next.exercise.groupID else { return }
        let name = next.exercise.definition.name(language)
        // VoiceOver hears the name, without a page that comes and goes under the finger.
        if voiceOver { return AccessibilityNotification.Announcement(language.text("Next: ", "Հաջորդը՝ ") + name).post() }
        let load = next.exercise.definition.unit.load(weight: next.weight, amount: next.amount, language)
        upNext = NextExerciseMoment.Content(finished: finished.definition.name(language), record: model.record(of: finished)?.now, name: name,
                                            target: store.target(of: next.exercise, language) ?? [language.sets(next.exercise.sets.count), load].compactMap { $0 }.joined(separator: " · "),
                                            clip: store.clip(for: next.exercise.definition.id), frames: store.profiles[next.exercise.definition.id]?.frames ?? [])
    }

    private func advance() {
        if let next = model.nextSet { open(next.exercise.id) } else { confirming = true }
    }

    private func showSummary() { completedWorkoutID = finished?.id }

    private func finish(at date: Date = Date()) {
        // Kept first, so that the page never stands empty.
        finished = store.active
        guard let id = store.finishActiveWorkout(at: date), let workout = store.completed.first(where: { $0.id == id }) else {
            finished = nil
            return
        }
        timer.cancel()
        guard FinishMoment.usualSeconds != nil else {
            withAnimation(.easeInOut(duration: 0.3)) { completedWorkoutID = id }
            return
        }
        // The ring fades in over the sets, and the summary takes their place once it hides them.
        withAnimation(.easeOut(duration: 0.35)) { finishMoment = FinishMoment.Content(workout) } completion: { showSummary() }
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

/// Answers changes of the running workout with a haptic and a short sound, also when a hold logs itself.
private struct WorkoutFeedback: ViewModifier {
    let session: WorkoutSession?
    @Environment(\.scenePhase) private var scenePhase

    private struct Progress: Equatable {
        var workout: UUID?
        var logged = 0, sets = 0, done = 0
    }

    private var progress: Progress {
        guard let session else { return Progress() }
        return Progress(workout: session.id, logged: session.loggedSets, sets: session.totalSets, done: session.exercises.count(where: \.isComplete))
    }

    func body(content: Content) -> some View {
        content
            .sensoryFeedback(trigger: progress) { old, new in
                guard old.workout == new.workout else { return nil }
                if new.logged > old.logged { return .success }
                // Undone or removed.
                return new.logged < old.logged || new.sets < old.sets ? .impact(weight: .light) : nil
            }
            .onChange(of: progress) { old, new in
                guard old.workout == new.workout, new.logged > old.logged, scenePhase == .active else { return }
                (new.done > old.done ? SoundEffect.exerciseDone : .setLogged).play()
            }
    }
}
