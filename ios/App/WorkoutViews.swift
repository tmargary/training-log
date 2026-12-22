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
    let hold: ((Int) -> Void)?
    let save: (Double?, Double, Int?) -> Bool
    @State private var editedWeight: String?
    @State private var editedAmount: String?
    @State private var rir: Int?
    @FocusState private var focused: Field?
    private enum Field { case weight, amount }

    init(language: TrainingLanguage, unit: ExerciseUnit, index: Int, initial: WorkoutSet? = nil,
         suggestion: WorkoutLogging.Entry? = nil, previous: WorkoutSet? = nil, isNext: Bool = false,
         hold: ((Int) -> Void)? = nil, save: @escaping (Double?, Double, Int?) -> Bool) {
        self.language = language; self.unit = unit; self.index = index; self.initial = initial
        self.suggestion = suggestion; self.previous = previous; self.isNext = isNext; self.hold = hold; self.save = save
        _rir = State(initialValue: initial?.rir)
    }

    private var weight: Binding<String> {
        Binding(get: { editedWeight ?? text(initial?.weightKg ?? suggestion?.weight) }, set: { editedWeight = $0 })
    }
    private var amount: Binding<String> {
        Binding(get: { editedAmount ?? text(initial?.amount ?? suggestion?.amount) }, set: { editedAmount = $0 })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(initial?.isDrop == true ? language.text("Drop set", "Drop-սեթ") : language.text("Set", "Մոտեցում") + " \(index)").font(.caption.bold())
                    .foregroundStyle(isNext ? Color.mint : .secondary)
                Spacer()
                if let previous, let value = previous.amount {
                    Text(language.text("Previous", "Նախորդը") + ": " + (previous.weightKg.map { $0.formatted() + " × " } ?? "") + value.formatted())
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            HStack(alignment: .bottom, spacing: 8) {
                if unit.needsWeight {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(language.text("kg", "կգ")).font(.caption)
                        TextField("—", text: weight).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                            .focused($focused, equals: .weight).accessibilityIdentifier("set-weight")
                            .accessibilityLabel(language.text("Weight in kilograms", "Քաշը կիլոգրամներով"))
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(unit.label(language)).font(.caption).lineLimit(1)
                    TextField("—", text: amount).keyboardType(unit.wholeNumber ? .numberPad : .decimalPad).textFieldStyle(.roundedBorder)
                        .focused($focused, equals: .amount).accessibilityIdentifier("set-amount")
                        .accessibilityLabel(unit.label(language))
                }
                if unit != .s || initial?.rir != nil {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("RIR").font(.caption)
                        Picker("RIR", selection: $rir) {
                            Text("—").tag(Int?.none)
                            ForEach(0...4, id: \.self) { Text($0 == 4 ? "4+" : String($0)).tag(Optional($0)) }
                            if let rir, rir > 4 { Text(String(rir)).tag(Optional(rir)) }
                        }.pickerStyle(.menu).labelsHidden().fixedSize()
                    }
                }
                Button {
                    if save(unit.needsWeight ? number(weight.wrappedValue) : nil, number(amount.wrappedValue) ?? 0, rir) { focused = nil }
                } label: {
                    Image(systemName: "checkmark").font(.headline).frame(minWidth: 32, minHeight: 30)
                }.buttonStyle(.glassProminent).tint(.mint)
                    .accessibilityLabel(language.text("Log set", "Գրանցել մոտեցումը")).accessibilityIdentifier("log-set")
                    .disabled(!validEntry)
            }
            if let hold {
                Button {
                    if let seconds = number(amount.wrappedValue), seconds >= 1, seconds <= 86400 { focused = nil; hold(Int(seconds)) }
                } label: { Label(language.text("Start hold timer", "Սկսել պահման ժամանակաչափը"), systemImage: "timer") }
                    .buttonStyle(.borderless).disabled(!validEntry)
            }
        }.padding(.vertical, 6)
    }

    private var validEntry: Bool {
        guard let secondsOrReps = number(amount.wrappedValue), secondsOrReps > 0, secondsOrReps <= 86400,
              !unit.wholeNumber || secondsOrReps.rounded() == secondsOrReps else { return false }
        if unit.needsWeight { guard let kg = number(weight.wrappedValue), kg >= 0, kg <= 10000 else { return false } }
        return true
    }
    private func text(_ value: Double?) -> String {
        value.map { $0.formatted(.number.grouping(.never).precision(.fractionLength(0...6)).locale(Locale(identifier: "en_US_POSIX"))) } ?? ""
    }
    private func number(_ text: String) -> Double? {
        guard let value = Double(text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")), value.isFinite else { return nil }
        return value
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
            Text(set.isDrop ? "↓" : "\(index)").foregroundStyle(.secondary)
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
    var body: some View {
        SetFormSheet(title: language.text("Edit set", "Խմբագրել մոտեցումը"), unit: selection.exercise.definition.unit,
                     index: selection.index, initial: selection.set, language: language) { weight, amount, rir in
            let saved = store.edit(selection.workoutID) {
                try $0.editSet(exerciseID: selection.exercise.id, setID: selection.set.id, weightKg: weight, amount: amount, rir: rir)
            }
            defer { store.errorMessage = nil }
            return saved ? nil : store.errorMessage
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
        .toolbar { Button(language.text("Edit", "Խմբագրել")) { amending = true }.accessibilityIdentifier("edit-workout") }
        .sheet(isPresented: $amending) {
            if let workout = store.workouts.first(where: { $0.id == workoutID }), let amendment = try? WorkoutAmendment(workout) {
                WorkoutAmendmentView(store: store, amendment: amendment, language: language)
            }
        }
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
