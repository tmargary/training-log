import SwiftUI
import TrainingCore

@MainActor
struct ActiveWorkoutView: View {
    @Bindable var store: WorkoutStore
    let language: TrainingLanguage
    let close: () -> Void
    @State private var picking = false
    @State private var replacing: UUID?
    @State private var confirming = false
    @State private var editing: SetSelection?
    @State private var discarding = false
    @State private var removing: UUID?
    @State private var completedWorkoutID: UUID?
    @State private var keepsOpen = false
    @State private var timer = RestTimerController()
    @State private var isCollapsed = false
    /// True once the totals at the top of the list are out of view.
    @State private var totalsHidden = false
    private let logging = WorkoutLogging()

    var body: some View {
        if let completedWorkoutID, let workout = store.completed.first(where: { $0.id == completedWorkoutID }) {
            WorkoutCompletionView(store: store, workout: workout, language: language, done: close)
        } else {
            logger
        }
    }

    private var logger: some View {
        ScrollViewReader { scroll in
            List {
                if let session = store.active {
                    let next = logging.next(in: session)
                    if session.isStale() && !keepsOpen { staleSection(session) }
                    Section {
                        WorkoutMetricsHeader(session: session, language: language)
                        WorkoutVitalsRow(workout: session, language: language) { weight, sleep in
                            store.capturingError { store.change { try $0.updateVitals(bodyWeightKg: weight, sleepHours: sleep) } }
                        }
                    }
                    if let next, let exercise = session.exercises.first(where: { $0.id == next.exerciseID }) {
                        Button {
                            withAnimation { scroll.scrollTo(next.setID, anchor: .center) }
                        } label: {
                            Label(language.text("Next: ", "Հաջորդը՝ ") + exercise.definition.name(language), systemImage: "arrow.down.circle.fill")
                        }.tint(.brand)
                    }
                    ForEach(session.exercises) { exercise in
                        exerciseSection(exercise, session: session, next: next)
                    }
                    Section {
                        Button { replacing = nil; picking = true } label: {
                            Label(language.text("Add exercise", "Ավելացնել վարժություն"), systemImage: "plus.circle")
                        }.accessibilityIdentifier("add-exercise")
                        NavigationLink(language.text("Workout notes", "Մարզման նշումներ")) {
                            WorkoutNoteEditor(store: store, workoutID: session.id, language: language)
                        }
                        Button { confirming = true } label: {
                            Text(language.text("Finish workout", "Ավարտել մարզումը")).fontWeight(.semibold)
                        }.disabled(session.loggedSets == 0).accessibilityIdentifier("finish-workout")
                        Button(language.text("Discard workout", "Չեղարկել մարզումը"), role: .destructive) { discarding = true }
                    }
                }
            }
            .motion(Motion.enter, value: store.active?.exercises)
            .scrollDismissesKeyboard(.interactively)
            .collapsesOnScroll($isCollapsed, automaticTarget: nextSetID)
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 110 } action: { _, hidden in totalsHidden = hidden }
            .onChange(of: nextSetID, initial: true) { _, id in
                if let id { withAnimation { scroll.scrollTo(id, anchor: .center) } }
            }
        }
        .safeAreaInset(edge: .bottom) {
            RestTimerBar(timer: timer, language: language, isCollapsed: $isCollapsed)
        }
        .navigationTitle(language.text("Workout", "Մարզում"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(language.text("Close", "Փակել"), systemImage: "xmark", action: close).labelStyle(.iconOnly)
            }
            ToolbarItem(placement: .principal) {
                if let session = store.active { WorkoutTitle(session: session, showsTotals: totalsHidden, language: language) }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(language.text("Finish", "Ավարտել")) { confirming = true }
                    .disabled((store.active?.loggedSets ?? 0) == 0)
            }
        }
        .sheet(isPresented: $picking) {
            ExercisePickerSheet(catalog: store.catalog, profiles: store.profiles, language: language) { exercise in
                let saved = store.change { session in
                    if let replacing { try session.replaceExercise(replacing, with: exercise) }
                    else { try session.addExercise(exercise) }
                }
                if saved { picking = false; replacing = nil }
            }
        }
        .sheet(item: $editing) { selection in SetEditingView(store: store, selection: selection, language: language) }
        .sensoryFeedback(.success, trigger: store.active?.loggedSets ?? 0) { old, new in new > old }
        .onAppear { timer.attach(to: store.active) }
        .onChange(of: store.active) { _, session in timer.attach(to: session) }
        .confirmationDialog(language.text("Remove this exercise and its sets?", "Հեռացնե՞լ վարժությունն ու մոտեցումները"), isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), titleVisibility: .visible) {
            Button(language.text("Remove exercise", "Հեռացնել վարժությունը"), role: .destructive) {
                if let removing { store.change { try $0.removeExercise(removing) }; self.removing = nil }
            }
        }
        .confirmationDialog(language.text("Discard this workout and its sets?", "Չեղարկե՞լ այս մարզումն ու մոտեցումները"), isPresented: $discarding, titleVisibility: .visible) {
            Button(language.text("Discard workout", "Չեղարկել մարզումը"), role: .destructive) {
                if let id = store.active?.id { store.delete(id); if store.active == nil { timer.cancel(); close() } }
            }
        }
        .errorAlert(language.text("Could not save", "Չհաջողվեց պահպանել"), message: $store.errorMessage)
        .confirmationDialog(language.text("Finish this workout?", "Ավարտե՞լ մարզումը"), isPresented: $confirming, titleVisibility: .visible) {
            Button(language.text("Finish", "Ավարտել")) { finish() }.accessibilityIdentifier("finish-confirm")
            Button(language.text("Cancel", "Չեղարկել"), role: .cancel) {}
        } message: {
            Text(language.text("Logged sets will be saved in history.", "Գրանցված մոտեցումները կպահպանվեն պատմության մեջ։"))
        }
    }

    private var nextSetID: UUID? { store.active.flatMap { logging.next(in: $0)?.setID } }

    private func startRest(after setID: UUID) {
        guard let current = store.active else { return }
        if let seconds = logging.rest(after: setID, in: current) {
            timer.start(seconds: seconds, title: language.text("Rest finished", "Հանգիստն ավարտված է"))
        } else { timer.cancel() }
    }

    private func duplicate(_ set: WorkoutSet, in exercise: WorkoutExercise) {
        var copy: UUID?
        if store.change({ copy = try $0.duplicateSet(exerciseID: exercise.id, setID: set.id) }), let copy { startRest(after: copy) }
    }

    private func remove(_ set: WorkoutSet, from exercise: WorkoutExercise) {
        store.change { try $0.removeSet(exerciseID: exercise.id, setID: set.id) }
    }

    private func finish(at date: Date = Date()) {
        if let id = store.finishActiveWorkout(at: date) { timer.cancel(); completedWorkoutID = id }
    }

    private func staleSection(_ session: WorkoutSession) -> some View {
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

    private func exerciseSection(_ exercise: WorkoutExercise, session: WorkoutSession, next: WorkoutLogging.Position?) -> some View {
        let previous = logging.previousSets(for: exercise, in: session, history: store.completed, aliases: store.aliases)
        let profile = store.profiles[exercise.definition.id]
        let complete = exercise.sets.allSatisfy(\.isLogged) && !exercise.sets.isEmpty
        return Section {
            if let prescription = exercise.prescription {
                Text(language.target(sets: prescription.sets, low: prescription.low, high: prescription.high) + (prescription.load.map { " · " + language.kilograms($0) } ?? "") + (prescription.rir.map { " · RIR \($0)" } ?? ""))
                    .font(.caption).foregroundStyle(Color.secondaryText)
            }
            ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                if set.isLogged {
                    Button { editing = SetSelection(workoutID: session.id, exercise: exercise, set: set, index: index + 1) } label: {
                        LoggedSetRow(set: set, unit: exercise.definition.unit, language: language, index: index + 1)
                    }.buttonStyle(.plain)
                    .rowActions(language, edit: { editing = SetSelection(workoutID: session.id, exercise: exercise, set: set, index: index + 1) },
                                duplicate: { duplicate(set, in: exercise) }, delete: { remove(set, from: exercise) })
                } else {
                    let entry = logging.entry(for: exercise, index: index, previous: previous, bodyweight: profile?.bodyweight ?? false, increment: store.weightStep(for: exercise.definition.id))
                    SetEditor(language: language, unit: exercise.definition.unit, index: index + 1, initial: set, suggestion: entry,
                              previous: previous.indices.contains(index) && !set.isDrop ? previous[index] : nil,
                              isNext: next?.setID == set.id, bar: store.barWeight(for: exercise.definition.id), hold: exercise.definition.unit == .s ? { seconds in
                        timer.start(seconds: seconds, title: language.text("Hold finished", "Պահումն ավարտված է"), holdSetID: set.id)
                    } : nil) { weight, amount, rir in
                        let saved = store.change { try $0.logSet(exerciseID: exercise.id, setID: set.id, weightKg: weight, amount: amount, rir: rir) }
                        if saved { startRest(after: set.id) }
                        return saved
                    }
                    .rowActions(language, delete: { remove(set, from: exercise) })
                }
            }
            Button { store.change { try $0.addSet(to: exercise.id) } } label: {
                Label(language.text("Add set", "Ավելացնել մոտեցում"), systemImage: "plus")
            }.accessibilityIdentifier("add-set")
            NavigationLink(language.text("Exercise notes", "Վարժության նշումներ")) {
                WorkoutNoteEditor(store: store, workoutID: session.id, exerciseID: exercise.id, language: language)
            }
        } header: {
            HStack {
                ExerciseThumbnail(name: profile?.frames.first, side: 36)
                VStack(alignment: .leading, spacing: 3) {
                    NavigationLink { ExerciseDetailView(store: store, exercise: exercise.definition, language: language) } label: {
                        Text(exercise.definition.name(language)).font(.headline)
                    }.buttonStyle(.plain)
                    if exercise.groupID != nil { Text(language.text("Superset", "Սուպերսեթ")).font(.caption).foregroundStyle(Color.brand) }
                }
                Spacer()
                if complete { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.success).accessibilityLabel(language.text("Exercise complete", "Վարժությունն ավարտված է")) }
                Menu {
                    Button(language.text("Replace exercise", "Փոխարինել վարժությունը")) { replacing = exercise.id; picking = true }
                        .disabled(exercise.sets.contains(where: \.isLogged))
                    if exercise.isRepetitionBased {
                        Button(language.text("Add drop set", "Ավելացնել drop-սեթ")) { store.change { try $0.addDropSet(to: exercise.id) } }
                    }
                    if exercise.groupID != nil {
                        Button(language.text("Ungroup superset", "Բաժանել սուպերսեթը")) { store.change { try $0.ungroup(exercise.id) } }
                    } else if let index = session.exercises.firstIndex(where: { $0.id == exercise.id }), session.exercises.indices.contains(index + 1), session.exercises[index + 1].groupID == nil {
                        Button(language.text("Superset with next", "Սուպերսեթ հաջորդի հետ")) { store.change { try $0.groupWithNext(exercise.id) } }
                    }
                    ExerciseOrderMenuItems(exerciseID: exercise.id, exercises: session.exercises, language: language) { offset in
                        store.change { try $0.moveExercise(exercise.id, by: offset) }
                    } remove: { removing = exercise.id }
                } label: { ExerciseMenuLabel(name: exercise.definition.name(language), language: language) }
            }
        }
    }
}

/// The screen title, replaced by the workout's running totals while their card is scrolled away.
private struct WorkoutTitle: View {
    let session: WorkoutSession
    let showsTotals: Bool
    let language: TrainingLanguage

    var body: some View {
        ZStack {
            if showsTotals {
                VStack(spacing: 0) {
                    WorkoutClock(start: session.startedAt).font(.headline)
                    Text("\(session.loggedSets)/\(session.totalSets) \(language.text("sets", "մոտեցում"))").font(.caption).foregroundStyle(Color.secondaryText)
                }.transition(.opacity)
            } else {
                Text(language.text("Workout", "Մարզում")).font(.headline).transition(.opacity)
            }
        }
        .motion(Motion.enter, value: showsTotals)
        .accessibilityElement(children: .combine)
    }
}

/// Time since the workout started, updated every second.
private struct WorkoutClock: View {
    let start: Date

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let seconds = max(0, Int(context.date.timeIntervalSince(start)))
            Text(String(format: "%d:%02d", seconds / 60, seconds % 60)).monospacedDigit()
        }
    }
}

struct WorkoutMetricsHeader: View {
    let session: WorkoutSession
    let language: TrainingLanguage
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            AdaptiveRow {
                VStack(alignment: .leading) {
                    Text(language.text("Duration", "Տևողություն")).font(.caption).foregroundStyle(Color.secondaryText)
                    WorkoutClock(start: session.startedAt).font(.title2.bold())
                }
                Spacer()
                VStack(alignment: .leading) {
                    Text(language.text("Volume · kg", "Ծավալ · կգ")).font(.caption).foregroundStyle(Color.secondaryText)
                    Text(WorkoutLogging().volume(session), format: .number.precision(.fractionLength(0))).font(.title2.bold()).rollingNumber(WorkoutLogging().volume(session))
                }
                Spacer()
                VStack(alignment: .leading) {
                    Text(language.text("Sets", "Մոտեցումներ")).font(.caption).foregroundStyle(Color.secondaryText)
                    Text("\(session.loggedSets)/\(session.totalSets)").font(.title2.bold()).rollingNumber(Double(session.loggedSets))
                }
            }
            ProgressView(value: Double(session.loggedSets), total: Double(max(1, session.totalSets))).tint(.mint)
                .motion(Motion.value, value: session.loggedSets)
                .accessibilityLabel(language.text("Workout progress", "Մարզման առաջընթաց"))
        }.padding(.vertical, 8)
    }
}
