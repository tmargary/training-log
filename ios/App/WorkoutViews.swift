import SwiftUI
import TrainingCore

@MainActor
struct ActiveWorkoutView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    let close: () -> Void
    @State private var picking = false
    @State private var confirming = false
    @State private var editing: SetSelection?
    @State private var discarding = false
    @StateObject private var timer = RestTimerController()

    var body: some View {
        List {
            if let session = store.active {
                Section { RestTimerView(timer: timer, language: language) }
                ForEach(session.exercises) { exercise in
                    Section {
                        if let prescription = exercise.prescription {
                            Text("\(prescription.sets) × \(prescription.low.formatted())–\(prescription.high.formatted())" + (prescription.load.map { " · \($0.formatted()) kg" } ?? "") + (prescription.rir.map { " · RIR \($0)" } ?? ""))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                            if set.isLogged {
                                Button {
                                    editing = SetSelection(workoutID: session.id, exercise: exercise, set: set, index: index + 1)
                                } label: {
                                    LoggedSetRow(set: set, unit: exercise.definition.unit, language: language, index: index + 1)
                                }.buttonStyle(.plain)
                            } else {
                                SetEditor(language: language, unit: exercise.definition.unit, index: index + 1) { weight, amount, rir in
                                    let saved = store.change { try $0.logSet(exerciseID: exercise.id, setID: set.id, weightKg: weight, amount: amount, rir: rir) }
                                    if saved { timer.start(seconds: exercise.prescription?.rest ?? 90, title: language.text("Rest finished", "Հանգիստն ավարտված է")) }
                                    return saved
                                }
                                .id(set.id)
                            }
                        }
                        .onDelete { offsets in
                            for index in offsets {
                                store.edit(session.id) { try $0.removeSet(exerciseID: exercise.id, setID: exercise.sets[index].id) }
                            }
                        }
                        Button {
                            store.change { try $0.addSet(to: exercise.id) }
                        } label: { Label(language.text("Add set", "Ավելացնել մոտեցում"), systemImage: "plus") }
                        .accessibilityIdentifier("add-set")
                        NavigationLink(language.text("Exercise notes", "Վարժության նշումներ")) {
                            WorkoutNoteEditor(store: store, workoutID: session.id, exerciseID: exercise.id, language: language)
                        }
                    } header: {
                        HStack {
                            Text(exercise.definition.name(language))
                            Spacer()
                            Menu {
                                Button(language.text("Move up", "Տեղափոխել վերև")) { store.edit(session.id) { try $0.moveExercise(exercise.id, by: -1) } }
                                    .disabled(session.exercises.first?.id == exercise.id)
                                Button(language.text("Move down", "Տեղափոխել ներքև")) { store.edit(session.id) { try $0.moveExercise(exercise.id, by: 1) } }
                                    .disabled(session.exercises.last?.id == exercise.id)
                                Button(language.text("Remove exercise", "Հեռացնել վարժությունը"), role: .destructive) { store.edit(session.id) { try $0.removeExercise(exercise.id) } }
                            } label: { Image(systemName: "ellipsis.circle") }
                        }
                    }
                }
                Section {
                    Button { picking = true } label: {
                        Label(language.text("Add exercise", "Ավելացնել վարժություն"), systemImage: "plus.circle")
                    }.accessibilityIdentifier("add-exercise")
                }
                Section {
                    NavigationLink(language.text("Workout notes", "Մարզման նշումներ")) {
                        WorkoutNoteEditor(store: store, workoutID: session.id, language: language)
                    }
                    Button { confirming = true } label: {
                        Text(language.text("Finish workout", "Ավարտել մարզումը")).fontWeight(.semibold)
                    }
                    .disabled(session.loggedSets == 0)
                    .accessibilityIdentifier("finish-workout")
                    Button(language.text("Discard workout", "Չեղարկել մարզումը"), role: .destructive) { discarding = true }
                }
            }
        }
        .navigationTitle(language.text("Workout", "Մարզում"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(language.text("Close", "Փակել"), systemImage: "xmark", action: close)
                    .labelStyle(.iconOnly)
            }
        }
        .sheet(isPresented: $picking) {
            NavigationStack {
                CatalogView(catalog: store.catalog, language: language) { exercise in
                    if store.change({ try $0.addExercise(exercise) }) { picking = false }
                }
                .toolbar { ToolbarItem(placement: .cancellationAction) {
                    Button(language.text("Cancel", "Չեղարկել")) { picking = false }
                } }
            }
        }
        .sheet(item: $editing) { selection in SetEditingView(store: store, selection: selection, language: language) }
        .sensoryFeedback(.success, trigger: store.active?.loggedSets ?? 0) { old, new in new > old }
        .confirmationDialog(language.text("Discard this workout and its sets?", "Չեղարկե՞լ այս մարզումն ու մոտեցումները"), isPresented: $discarding, titleVisibility: .visible) {
            Button(language.text("Discard workout", "Չեղարկել մարզումը"), role: .destructive) {
                if let id = store.active?.id { store.delete(id); if store.active == nil { timer.cancel(); close() } }
            }
        }
        .alert(language.text("Could not save", "Չհաջողվեց պահպանել"), isPresented: Binding(
            get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { store.errorMessage = nil }
        } message: { Text(store.errorMessage ?? "") }
        .confirmationDialog(language.text("Finish this workout?", "Ավարտե՞լ մարզումը"), isPresented: $confirming, titleVisibility: .visible) {
            Button(language.text("Finish", "Ավարտել")) {
                if store.change({ try $0.finish() }) { timer.cancel(); close() }
            }.accessibilityIdentifier("finish-confirm")
            Button(language.text("Cancel", "Չեղարկել"), role: .cancel) {}
        } message: {
            Text(language.text("Logged sets will be saved in history.", "Գրանցված մոտեցումները կպահպանվեն պատմության մեջ։"))
        }
    }
}

struct SetEditor: View {
    let language: TrainingLanguage
    let unit: ExerciseUnit
    let index: Int
    let save: (Double?, Double, Int?) -> Bool
    @State private var weight = ""
    @State private var amount = ""
    @State private var rir: Int? = nil
    @FocusState private var focused: Field?
    private enum Field { case weight, amount }

    init(language: TrainingLanguage, unit: ExerciseUnit, index: Int, initial: WorkoutSet? = nil, save: @escaping (Double?, Double, Int?) -> Bool) {
        self.language = language; self.unit = unit; self.index = index; self.save = save
        _weight = State(initialValue: initial?.weightKg.map(String.init(describing:)) ?? "")
        _amount = State(initialValue: initial?.amount.map(String.init(describing:)) ?? "")
        _rir = State(initialValue: initial?.rir)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(language.text("Set", "Մոտեցում") + " \(index)").font(.caption).foregroundStyle(.secondary)
            HStack(alignment: .top, spacing: 12) {
                if unit.needsWeight {
                    VStack(alignment: .leading) {
                        Text(language.text("Weight · kg", "Քաշ · կգ")).font(.caption)
                        TextField("0", text: $weight)
                            .keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                            .focused($focused, equals: .weight)
                            .accessibilityIdentifier("set-weight")
                    }
                }
                VStack(alignment: .leading) {
                    Text(unit.label(language)).font(.caption)
                    TextField("0", text: $amount)
                        .keyboardType(unit.wholeNumber ? .numberPad : .decimalPad)
                        .textFieldStyle(.roundedBorder)
                        .focused($focused, equals: .amount)
                        .accessibilityIdentifier("set-amount")
                }
            }
            Picker(language.text("Reps in reserve", "Պահուստային կրկնություններ"), selection: $rir) {
                Text("—").tag(Int?.none)
                ForEach(0...4, id: \.self) { Text(String($0)).tag(Optional($0)) }
            }
            .pickerStyle(.menu)
            Button {
                if save(unit.needsWeight ? number(weight) : nil, number(amount) ?? 0, rir) { focused = nil }
            } label: {
                Label(language.text("Log set", "Գրանցել մոտեցումը"), systemImage: "checkmark")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.mint)
            .accessibilityIdentifier("log-set")
            .disabled(number(amount) == nil || (unit.needsWeight && number(weight) == nil))
        }
        .padding(.vertical, 8)
    }

    private func number(_ text: String) -> Double? {
        Double(text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: "."))
    }
}

struct LoggedSetRow: View {
    let set: WorkoutSet
    let unit: ExerciseUnit
    let language: TrainingLanguage
    let index: Int

    var body: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            Text("\(index)").foregroundStyle(.secondary)
            Spacer()
            if let weight = set.weightKg {
                Text(weight, format: .number) + Text(" " + language.text("kg", "կգ") + " · ")
            }
            Text(set.amount ?? 0, format: .number)
            Text(unit.label(language)).foregroundStyle(.secondary).font(.caption)
            if let rir = set.rir { Text("RIR \(rir)").font(.caption).foregroundStyle(.secondary) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("logged-set")
    }
}

struct CatalogView: View {
    let catalog: [ExerciseDefinition]
    let language: TrainingLanguage
    var choose: ((ExerciseDefinition) -> Void)? = nil
    @State private var query = ""

    var body: some View {
        List {
            ForEach(catalog.filter { $0.matches(query) }.sorted { $0.name(language).localizedStandardCompare($1.name(language)) == .orderedAscending }) { exercise in
                if let choose {
                    Button { choose(exercise) } label: { row(exercise) }
                        .accessibilityIdentifier("exercise-" + exercise.id)
                } else {
                    row(exercise)
                        .accessibilityIdentifier("exercise-" + exercise.id)
                }
            }
        }
        .searchable(text: $query, prompt: language.text("Search exercises", "Որոնել վարժություններ"))
        .navigationTitle(language.text("Exercises", "Վարժություններ"))
    }

    private func row(_ exercise: ExerciseDefinition) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(exercise.name(language)).foregroundStyle(.primary)
            Text(exercise.unit.label(language)).font(.caption).foregroundStyle(.secondary)
        }
    }
}

@MainActor
struct HistoryView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage

    var body: some View {
        List(store.completed) { workout in
            NavigationLink {
                WorkoutDetailView(store: store, workoutID: workout.id, language: language)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(workout.startedAt, format: .dateTime.weekday().day().month())
                        .font(.headline)
                    Text("\(workout.loggedSets) " + language.text("sets", "մոտեցում")).foregroundStyle(.secondary)
                }
            }.accessibilityIdentifier("history-session")
        }
        .overlay {
            if store.completed.isEmpty {
                ContentUnavailableView(language.text("No workouts yet", "Դեռ մարզումներ չկան"), systemImage: "calendar", description: Text(language.text("Finished workouts appear here.", "Ավարտված մարզումները կհայտնվեն այստեղ։")))
            }
        }
        .navigationTitle(language.text("History", "Պատմություն"))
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
    @ObservedObject var store: WorkoutStore
    let selection: SetSelection
    let language: TrainingLanguage
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                SetEditor(language: language, unit: selection.exercise.definition.unit, index: selection.index, initial: selection.set) { weight, amount, rir in
                    let saved = store.edit(selection.workoutID) {
                        try $0.editSet(exerciseID: selection.exercise.id, setID: selection.set.id, weightKg: weight, amount: amount, rir: rir)
                    }
                    if saved { dismiss() }; return saved
                }
                if let error = store.errorMessage { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle(language.text("Edit set", "Խմբագրել մոտեցումը"))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Չեղարկել")) { dismiss() } } }
        }
    }
}

@MainActor
struct WorkoutDetailView: View {
    @ObservedObject var store: WorkoutStore
    let workoutID: UUID
    let language: TrainingLanguage
    @State private var editing: SetSelection?
    @State private var deleting = false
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
                        if let note = exercise.note, !note.isEmpty { Text(note).font(.callout).foregroundStyle(.secondary) }
                        NavigationLink(language.text("Exercise notes", "Վարժության նշումներ")) { WorkoutNoteEditor(store: store, workoutID: workout.id, exerciseID: exercise.id, language: language) }
                        ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                            if set.isLogged {
                                Button { editing = SetSelection(workoutID: workout.id, exercise: exercise, set: set, index: index + 1) } label: {
                                    LoggedSetRow(set: set, unit: exercise.definition.unit, language: language, index: index + 1)
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                }
                Button(language.text("Delete workout", "Ջնջել մարզումը"), role: .destructive) { deleting = true }
            }
        }
        .navigationTitle(language.text("Workout details", "Մարզման մանրամասներ"))
        .sheet(item: $editing) { SetEditingView(store: store, selection: $0, language: language) }
        .confirmationDialog(language.text("Delete this workout?", "Ջնջե՞լ այս մարզումը"), isPresented: $deleting, titleVisibility: .visible) {
            Button(language.text("Delete", "Ջնջել"), role: .destructive) { store.delete(workoutID); if store.errorMessage == nil { dismiss() } }
        }
    }
}

@MainActor
struct WorkoutNoteEditor: View {
    @ObservedObject var store: WorkoutStore
    let workoutID: UUID
    var exerciseID: UUID? = nil
    let language: TrainingLanguage
    @State private var note = ""
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Form {
            TextField(language.text("Notes", "Նշումներ"), text: $note, axis: .vertical).lineLimit(5...15)
            Text("\(note.count) / 4000").font(.caption).foregroundStyle(.secondary)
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
