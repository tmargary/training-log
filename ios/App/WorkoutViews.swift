import SwiftUI
import TrainingCore

struct SetEditor: View {
    let language: TrainingLanguage
    let unit: ExerciseUnit
    let index: Int
    let initial: WorkoutSet?
    let suggestion: WorkoutLogging.Entry?
    let previous: WorkoutSet?
    let isNext: Bool
    let bar: Double?
    /// Kilograms added or removed by one tap.
    let step: Double
    let hold: ((Int) -> Void)?
    let draftChanged: ((SetDraft) -> Void)?
    let save: (Double?, Double, Int?) -> Bool
    @State private var editedWeight: String?
    @State private var editedAmount: String?
    @State private var rir: Int?
    @FocusState private var focused: Field?
    private enum Field { case weight, amount }
    @Environment(\.dynamicTypeSize) private var typeSize

    init(language: TrainingLanguage, unit: ExerciseUnit, index: Int, initial: WorkoutSet? = nil,
         suggestion: WorkoutLogging.Entry? = nil, previous: WorkoutSet? = nil, isNext: Bool = false, bar: Double? = nil, step: Double = 2.5,
         hold: ((Int) -> Void)? = nil, draft: SetDraft? = nil, draftChanged: ((SetDraft) -> Void)? = nil, save: @escaping (Double?, Double, Int?) -> Bool) {
        self.language = language; self.unit = unit; self.index = index; self.initial = initial
        self.suggestion = suggestion; self.previous = previous; self.isNext = isNext; self.bar = bar; self.step = step; self.hold = hold; self.draftChanged = draftChanged; self.save = save
        _editedWeight = State(initialValue: draft?.weight)
        _editedAmount = State(initialValue: draft?.amount)
        _rir = State(initialValue: draft?.rir ?? initial?.rir)
    }

    private var weight: Binding<String> {
        Binding(get: { editedWeight ?? text(initial?.weightKg ?? suggestion?.weight) }, set: { editedWeight = $0 })
    }
    private var amount: Binding<String> {
        Binding(get: { editedAmount ?? text(initial?.amount ?? suggestion?.amount) }, set: { editedAmount = $0 })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(initial?.isDrop == true ? language.text("Drop set", "Drop-սեթ") : language.text("Set", "Մոտեցում") + " \(index)")
                    .font(.headline).foregroundStyle(isNext ? Color.brand : .primary)
                Spacer()
                if let previous, let load = unit.load(weight: previous.weightKg, amount: previous.amount, language) {
                    Text(language.text("Last time ", "Նախորդը՝ ") + load).font(.subheadline).foregroundStyle(Color.secondaryText)
                }
            }
            fieldLayout {
                if unit.needsWeight {
                    StepperField(title: language.text("kg", "կգ"), name: language.text("Weight in kilograms", "Քաշը կիլոգրամներով"), text: weight, step: step,
                                 keyboard: .decimalPad, identifier: "set-weight", language: language).focused($focused, equals: .weight)
                }
                StepperField(title: unit.label(language), name: unit.label(language), text: amount, step: unit == .s ? 5 : 1,
                             keyboard: unit.wholeNumber ? .numberPad : .decimalPad, identifier: "set-amount", language: language).focused($focused, equals: .amount)
            }
            if isNext, let bar, let total = Double(userInput: weight.wrappedValue), let loading = PlateLoading(total: total, bar: bar) {
                PlateLoadingRow(loading: loading, language: language)
            }
            if unit != .s || initial?.rir != nil {
                HStack(spacing: 12) {
                    Text("RIR").font(.subheadline).foregroundStyle(Color.secondaryText)
                        .accessibilityLabel(language.text("Reps in reserve", "Պահուստային կրկնություններ"))
                    Picker("RIR", selection: $rir) {
                        Text("—").tag(Int?.none)
                        ForEach(0...4, id: \.self) { Text($0 == 4 ? "4+" : String($0)).tag(Optional($0)) }
                        if let rir, rir > 4 { Text(String(rir)).tag(Optional(rir)) }
                    }.pickerStyle(.segmented).labelsHidden()
                }
            }
            if let hold {
                Button {
                    if let seconds = Double(userInput: amount.wrappedValue), seconds >= 1, seconds <= 86400 { focused = nil; hold(Int(seconds)) }
                } label: { Label(language.text("Start hold timer", "Սկսել պահման ժամանակաչափը"), systemImage: "timer") }
                    .buttonStyle(.borderless).disabled(!validEntry)
            }
            Button {
                if save(unit.needsWeight ? Double(userInput: weight.wrappedValue) : nil, Double(userInput: amount.wrappedValue) ?? 0, rir) { focused = nil }
            } label: {
                WideButtonLabel(title: language.text("Log set", "Գրանցել մոտեցումը"), systemImage: "checkmark")
            }
            .buttonStyle(.glassProminent).tint(.prominentFill).accessibilityIdentifier("log-set").disabled(!validEntry)
        }
        .padding(.vertical, 8)
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
        .onChange(of: SetDraft(weight: editedWeight, amount: editedAmount, rir: rir)) { _, draft in draftChanged?(draft) }
    }

    private var fieldLayout: AnyLayout {
        typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
    }

    private var validEntry: Bool {
        unit.accepts(weight: Double(userInput: weight.wrappedValue), amount: Double(userInput: amount.wrappedValue))
    }
    private func text(_ value: Double?) -> String {
        value.map(\.inputText) ?? ""
    }
}

/// A set that waits for its turn, on one line with the values it would be logged with.
struct WaitingSetRow: View {
    let planned: NextSet
    let language: TrainingLanguage

    var body: some View {
        AdaptiveRow {
            Image(systemName: "circle").foregroundStyle(Color.secondaryText).accessibilityHidden(true)
            Text(planned.set.isDrop ? "↓" : "\(planned.number)").foregroundStyle(Color.secondaryText)
            Spacer()
            Text(planned.exercise.definition.unit.load(weight: planned.weight, amount: planned.amount, language) ?? "—").foregroundStyle(Color.secondaryText)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(language.text("Opens this set for logging", "Բացում է մոտեցումը գրանցելու համար"))
    }
}

struct LoggedSetRow: View {
    let set: WorkoutSet
    let unit: ExerciseUnit
    let language: TrainingLanguage
    let index: Int

    var body: some View {
        AdaptiveRow {
            Image(systemName: set.needsReview ? "questionmark.circle.fill" : "checkmark.circle.fill")
                .foregroundStyle(set.needsReview ? Color.caution : .success).accessibilityHidden(true)
            Text(set.isDrop ? "↓" : "\(index)").foregroundStyle(Color.secondaryText)
            Spacer()
            if set.needsReview {
                VStack(alignment: .trailing, spacing: 2) {
                    if let entry = set.originalEntry { Text(entry) }
                    Text(language.text("Needs review", "Ստուգել")).font(.caption).foregroundStyle(Color.caution)
                }
            } else {
                Text(unit.load(weight: set.weightKg, amount: set.amount ?? 0, language) ?? "").fontWeight(.medium).monospacedDigit()
            }
            if let rir = set.rir { Text("RIR \(rir)").font(.caption).foregroundStyle(Color.secondaryText) }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("logged-set")
    }
}

struct CatalogView: View {
    let catalog: [ExerciseDefinition]
    let profiles: [String: ExerciseProfile]
    let language: TrainingLanguage
    let choose: (ExerciseDefinition) -> Void
    @State private var filter = ExerciseFilter()

    var body: some View {
        List {
            ForEach(filter.apply(to: catalog, profiles: profiles, language: language)) { exercise in
                Button { choose(exercise) } label: { ExerciseRow(exercise: exercise, profile: profiles[exercise.id], language: language) }
                    .accessibilityIdentifier("exercise-" + exercise.id)
            }
        }
        .toolbar { ToolbarItem(placement: .primaryAction) { MuscleFilterMenu(muscle: $filter.muscle, language: language) } }
        .searchable(text: $filter.query, prompt: language.text("Search exercises", "Որոնել վարժություններ"))
        .navigationTitle(language.text("Exercises", "Վարժություններ"))
    }

}

struct ExerciseRow: View {
    let exercise: ExerciseDefinition
    let profile: ExerciseProfile?
    let language: TrainingLanguage

    /// Set where opening the exercise should grow from its picture.
    var zoom: Namespace.ID? = nil

    /// Main muscles, plus the unit when it is not plain repetitions.
    private var detail: String {
        let muscles = profile?.primaryMuscles(order: MuscleNames.order).map { MuscleNames.name($0, language) } ?? []
        let unit = exercise.unit == .reps && !muscles.isEmpty ? [] : [exercise.unit.label(language)]
        return ((muscles.isEmpty ? [] : [muscles.joined(separator: ", ")]) + unit).joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 14) {
            ExerciseThumbnail(name: profile?.frames.first).zoomSource(exercise.id, in: zoom)
            VStack(alignment: .leading, spacing: 3) {
                Text(exercise.name(language)).font(.body.weight(.medium)).foregroundStyle(Color.primary)
                Text(detail).font(.caption).foregroundStyle(Color.secondaryText)
            }
        }
    }
}

@MainActor
struct HistoryView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var query = ""

    var body: some View {
        let months = WorkoutHistory().months(store.completed, matching: query)
        List(months) { month in
            Section {
                ForEach(month.workouts) { workout in
                    NavigationLink {
                        WorkoutDetailView(store: store, workoutID: workout.id, language: language)
                    } label: {
                        HistoryRow(workout: workout, language: language)
                    }.accessibilityIdentifier("history-session")
                    .workoutRowActions(workout, store: store, language: language)
                }
            } header: {
                Text(month.id, format: .dateTime.month(.wide).year())
            }
        }
        .motion(Motion.enter, value: months)
        .searchable(text: $query, prompt: language.text("Search exercises and notes", "Որոնել վարժություններ և նշումներ"))
        .overlay {
            if !store.completed.isEmpty && months.isEmpty { ContentUnavailableView.search(text: query) }
            if store.completed.isEmpty {
                ContentUnavailableView(language.text("No workouts yet", "Դեռ մարզումներ չկան"), systemImage: "calendar", description: Text(language.text("Finished workouts appear here.", "Ավարտված մարզումները կհայտնվեն այստեղ։")))
            }
        }
        .navigationTitle(language.text("History", "Պատմություն")).compactLargeTitle()
    }
}

private struct HistoryRow: View {
    let workout: WorkoutSession
    let language: TrainingLanguage

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Text(workout.startedAt, format: .dateTime.weekday(.abbreviated)).font(.caption2)
                Text(workout.startedAt, format: .dateTime.day()).font(.title3.bold()).monospacedDigit()
            }
            .foregroundStyle(Color.brand)
            .frame(minWidth: 48, minHeight: 48)
            .background(.mint.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(workout.trainedExercises.map { $0.definition.name(language) }.joined(separator: ", "))
                    .font(.subheadline.weight(.medium)).lineLimit(2)
                Text(summary).font(.caption).foregroundStyle(Color.secondaryText)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var summary: String {
        let volume = WorkoutLogging().volume(workout)
        return [
            "\(workout.loggedSets) \(language.text("sets", "մոտեցում"))",
            volume > 0 ? language.kilograms(volume, digits: 0) : nil,
            workout.durationMinutes.flatMap { $0 > 0 ? language.minutes($0) : nil }
        ].compactMap { $0 }.joined(separator: " · ")
    }
}

struct SetSelection: Identifiable {
    let id = UUID()
    let workoutID: UUID
    let exercise: WorkoutExercise
    let set: WorkoutSet
    let index: Int
}

@MainActor
struct SetEditingView: View {
    let store: WorkoutStore
    let selection: SetSelection
    let language: TrainingLanguage
    var body: some View {
        SetFormSheet(title: language.text("Edit set", "Խմբագրել մոտեցումը"), unit: selection.exercise.definition.unit,
                     index: selection.index, initial: selection.set, language: language) { weight, amount, rir in
            store.capturingError {
                store.edit(selection.workoutID) {
                    try $0.editSet(exerciseID: selection.exercise.id, setID: selection.set.id, weightKg: weight, amount: amount, rir: rir)
                }
            }
        }
    }
}

@MainActor
struct WorkoutDetailView: View {
    let store: WorkoutStore
    let workoutID: UUID
    let language: TrainingLanguage
    @State private var editing: SetSelection?
    @State private var deleting = false
    @State private var amending = false
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        List {
            if let workout = store.workouts.first(where: { $0.id == workoutID }) {
                Section { Text(workout.startedAt, format: .dateTime.day().month().year().hour().minute()) }
                Section {
                    if let note = workout.note, !note.isEmpty { Text(note) }
                    NavigationLink(language.text("Workout notes", "Մարզման նշումներ")) { WorkoutNoteEditor(store: store, workoutID: workout.id, language: language) }
                }
                ForEach(workout.exercises) { exercise in
                    Section(exercise.definition.name(language)) {
                        if let note = exercise.note, !note.isEmpty { Text(note).font(.callout).foregroundStyle(Color.secondaryText) }
                        NavigationLink(language.text("Exercise notes", "Վարժության նշումներ")) { WorkoutNoteEditor(store: store, workoutID: workout.id, exerciseID: exercise.id, language: language) }
                        ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                            if set.isLogged {
                                Button { editing = SetSelection(workoutID: workout.id, exercise: exercise, set: set, index: index + 1) } label: {
                                    LoggedSetRow(set: set, unit: exercise.definition.unit, language: language, index: index + 1)
                                }.buttonStyle(.plain)
                                .rowActions(language, edit: { editing = SetSelection(workoutID: workout.id, exercise: exercise, set: set, index: index + 1) },
                                            duplicate: set.needsReview ? nil : { store.edit(workout.id) { _ = try $0.duplicateSet(exerciseID: exercise.id, setID: set.id) } },
                                            delete: { remove(set, from: exercise, in: workout) })
                            }
                        }
                    }
                }
                Button(language.text("Delete workout", "Ջնջել մարզումը"), role: .destructive) { deleting = true }
            }
        }
        .navigationTitle(language.text("Workout details", "Մարզման մանրամասներ"))
        .toolbar { Button(language.text("Edit", "Խմբագրել")) { amending = true }.accessibilityIdentifier("edit-workout") }
        .sheet(isPresented: $amending) {
            if let workout = store.workouts.first(where: { $0.id == workoutID }), let amendment = try? WorkoutAmendment(workout) {
                WorkoutAmendmentView(store: store, amendment: amendment, language: language)
            }
        }
        .sheet(item: $editing) { SetEditingView(store: store, selection: $0, language: language) }
        .motion(Motion.enter, value: store.workouts)
        .confirmsWorkoutDeletion(language, isPresented: $deleting) { store.delete(workoutID); if store.errorMessage == nil { dismiss() } }
    }

    /// A finished workout needs at least one set, so removing the last one means deleting the workout.
    private func remove(_ set: WorkoutSet, from exercise: WorkoutExercise, in workout: WorkoutSession) {
        if workout.loggedSets == 1 { deleting = true }
        else { store.edit(workout.id) { try $0.removeSet(exerciseID: exercise.id, setID: set.id) } }
    }
}

@MainActor
struct WorkoutNoteEditor: View {
    let store: WorkoutStore
    let workoutID: UUID
    var exerciseID: UUID? = nil
    let language: TrainingLanguage
    @State private var note = ""
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Form {
            TextField(language.text("Notes", "Նշումներ"), text: $note, axis: .vertical).lineLimit(5...15)
            Text("\(note.count) / 4000").font(.caption).foregroundStyle(Color.secondaryText)
        }
        .navigationTitle(language.text("Notes", "Նշումներ"))
        .toolbar { Button(language.text("Save", "Պահպանել")) {
            if store.edit(workoutID, mutation: { try $0.updateNote(note, exerciseID: exerciseID) }) { dismiss() }
        }.disabled(note.count > 4000) }
        .onAppear {
            guard let workout = store.workouts.first(where: { $0.id == workoutID }) else { return }
            note = exerciseID.flatMap { id in workout.exercises.first { $0.id == id }?.note } ?? (exerciseID == nil ? workout.note : nil) ?? ""
        }
    }
}
