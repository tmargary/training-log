import SwiftUI
import TrainingCore

@MainActor
struct ActiveWorkoutView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    let close: () -> Void
    @State private var picking = false
    @State private var confirming = false

    var body: some View {
        List {
            if let session = store.active {
                ForEach(session.exercises) { exercise in
                    Section {
                        ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                            if set.isLogged {
                                LoggedSetRow(set: set, unit: exercise.definition.unit, language: language, index: index + 1)
                            } else {
                                SetEditor(language: language, unit: exercise.definition.unit, index: index + 1) { weight, amount, rir in
                                    store.change { try $0.logSet(exerciseID: exercise.id, setID: set.id, weightKg: weight, amount: amount, rir: rir) }
                                }
                                .id(set.id)
                            }
                        }
                        Button {
                            store.change { try $0.addSet(to: exercise.id) }
                        } label: { Label(language.text("Add set", "Ավելացնել մոտեցում"), systemImage: "plus") }
                        .accessibilityIdentifier("add-set")
                    } header: { Text(exercise.definition.name(language)) }
                }
                Section {
                    Button { picking = true } label: {
                        Label(language.text("Add exercise", "Ավելացնել վարժություն"), systemImage: "plus.circle")
                    }.accessibilityIdentifier("add-exercise")
                }
                Section {
                    Button { confirming = true } label: {
                        Text(language.text("Finish workout", "Ավարտել մարզումը")).fontWeight(.semibold)
                    }
                    .disabled(session.loggedSets == 0)
                    .accessibilityIdentifier("finish-workout")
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
        .alert(language.text("Could not save", "Չհաջողվեց պահպանել"), isPresented: Binding(
            get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { store.errorMessage = nil }
        } message: { Text(store.errorMessage ?? "") }
        .confirmationDialog(language.text("Finish this workout?", "Ավարտե՞լ մարզումը"), isPresented: $confirming, titleVisibility: .visible) {
            Button(language.text("Finish", "Ավարտել")) {
                if store.change({ try $0.finish() }) { close() }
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
                List {
                    ForEach(workout.exercises) { exercise in
                        Section(exercise.definition.name(language)) {
                            ForEach(Array(exercise.sets.filter(\.isLogged).enumerated()), id: \.element.id) { index, set in
                                LoggedSetRow(set: set, unit: exercise.definition.unit, language: language, index: index + 1)
                            }
                        }
                    }
                }.navigationTitle(workout.startedAt.formatted(date: .abbreviated, time: .omitted))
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
