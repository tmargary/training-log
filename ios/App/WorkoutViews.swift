import SwiftUI
import TrainingCore

struct SetEditor: View {
    let language: TrainingLanguage
    let measure: SetMeasure
    /// The choice between minutes and seconds. Nil when the exercise is not counted in time.
    let timeUnit: Binding<TimeUnit>?
    let index: Int
    /// How many sets the exercise has. Given only in a running workout, where the set's position is shown large.
    let total: Int?
    let initial: WorkoutSet?
    /// The style the set most likely has.
    let style: SetStyle
    /// What a set of a style begins with, and what it was last time.
    let suggest: ((SetStyle) -> (entry: WorkoutLogging.Entry, previous: WorkoutSet?))?
    let isNext: Bool
    let bar: Double?
    /// Kilograms added or removed by one tap.
    let step: Double
    let hold: ((Int) -> Void)?
    /// The rest of a superset round, which can be logged together with this set.
    struct Round { let count: Int; let log: () -> Void }
    let round: Round?
    /// Whether this set takes its turn right after another was logged.
    let isFresh: () -> Bool
    let draftChanged: ((SetDraft) -> Void)?
    let save: (Double?, Double, Int?, SetStyle, Double?) -> Bool
    @State private var chosenStyle: SetStyle?
    @State private var editedWeight: String?
    @State private var editedAmount: String?
    @State private var editedLevel: String?
    @State private var rir: Int?
    /// Counts taps on the log button that could not be stored.
    @State private var rejections = 0
    @FocusState private var focused: Field?
    private enum Field { case weight, amount, level }
    @Environment(\.dynamicTypeSize) private var typeSize

    init(language: TrainingLanguage, measure: SetMeasure, timeUnit: Binding<TimeUnit>? = nil, index: Int, total: Int? = nil, initial: WorkoutSet? = nil,
         style: SetStyle = .standard, suggest: ((SetStyle) -> (entry: WorkoutLogging.Entry, previous: WorkoutSet?))? = nil, isNext: Bool = false, bar: Double? = nil, step: Double = 2.5,
         hold: ((Int) -> Void)? = nil, round: Round? = nil, isFresh: @escaping () -> Bool = { false }, draft: SetDraft? = nil, draftChanged: ((SetDraft) -> Void)? = nil, save: @escaping (Double?, Double, Int?, SetStyle, Double?) -> Bool) {
        self.language = language; self.measure = measure; self.timeUnit = timeUnit; self.index = index; self.total = total; self.initial = initial
        self.style = style; self.suggest = suggest; self.isNext = isNext; self.bar = bar; self.step = step; self.hold = hold; self.round = round; self.isFresh = isFresh; self.draftChanged = draftChanged; self.save = save
        _editedWeight = State(initialValue: draft?.weight)
        _editedAmount = State(initialValue: draft?.amount.map { text in measure.unit == .s ? Double(userInput: text).map(measure.time.text) ?? text : text })
        _editedLevel = State(initialValue: draft?.level)
        _rir = State(initialValue: draft?.rir ?? initial?.rir)
        _chosenStyle = State(initialValue: draft?.style)
    }

    private var unit: ExerciseUnit { measure.unit }
    private var currentStyle: SetStyle { chosenStyle ?? style }
    private var suggestion: WorkoutLogging.Entry? { suggest?(currentStyle).entry }

    private var suggestedWeight: Double? { suggestion?.weight ?? initial?.weightKg }
    private var suggestedAmount: Double? { initial?.amount ?? suggestion?.amount }
    /// What logging stores. Without any weight, that is zero.
    private var weightValue: Double? { unit.needsWeight ? SetDraft.value(editedWeight, otherwise: suggestedWeight ?? 0) : nil }
    private var amountValue: Double? {
        guard let editedAmount, !editedAmount.trimmingCharacters(in: .whitespaces).isEmpty else { return suggestedAmount }
        return amountNumber(editedAmount)
    }
    private var suggestedLevel: Double? { initial?.level ?? suggestion?.level }
    /// Zero stands for none. Nil when the text cannot be read.
    private var levelValue: Double? { measure.level == nil ? initial?.level ?? 0 : SetDraft.value(editedLevel, otherwise: suggestedLevel ?? 0) }
    private var level: Binding<String> {
        Binding(get: { editedLevel ?? text(suggestedLevel) }, set: { editedLevel = $0 })
    }

    /// Time is a number of seconds, however it is typed.
    private func amountNumber(_ text: String) -> Double? { unit == .s ? measure.time.seconds(from: text) : Double(userInput: text) }
    private func amountText(_ value: Double) -> String { unit == .s ? measure.time.text(value) : value.inputText }

    private var weight: Binding<String> {
        Binding(get: { editedWeight ?? text(suggestedWeight) }, set: { editedWeight = $0 })
    }
    private var amount: Binding<String> {
        Binding(get: { editedAmount ?? suggestedAmount.map { amountText($0) } ?? "" }, set: { editedAmount = $0 })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            AdaptiveRow {
                if total != nil {
                    Text("\(index)").font(.title2.bold()).monospacedDigit().foregroundStyle(.white)
                        .padding(8).frame(minWidth: 44, minHeight: 44).background(Color.prominentFill, in: Circle()).lands(ring: .brand, when: isFresh).accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(total == nil ? .headline : .title2.bold()).foregroundStyle(isNext ? Color.brand : .primary)
                        .accessibilityIdentifier("current-set")
                    if let previous = suggest?(currentStyle).previous, let load = measure.load(weight: previous.weightKg, amount: previous.amount, level: previous.level, language) {
                        Text(language.text("Last time ", "Նախորդը՝ ") + load).font(.subheadline).foregroundStyle(Color.secondaryText)
                    }
                }.lands(shift: 80, when: isFresh).frame(maxWidth: .infinity, alignment: .leading)
                if !SetStyle.options(for: unit).isEmpty { styleMenu }
            }
            fieldLayout {
                if unit.needsWeight {
                    StepperField(title: language.text("kg", "կգ"), name: language.text("Weight in kilograms", "Քաշը կիլոգրամներով"), text: weight, placeholder: text(suggestedWeight ?? 0), step: step,
                                 keyboard: .decimalPad, identifier: "set-weight", language: language).focused($focused, equals: .weight)
                }
                StepperField(title: measure.label(language), name: measure.label(language), text: amount, placeholder: suggestedAmount.map { amountText($0) } ?? "—",
                             step: unit == .s ? measure.time.step : 1, read: { amountNumber($0) }, write: { amountText($0) }, timeUnit: timeUnit,
                             keyboard: unit.wholeNumber && measure.time == .seconds ? .numberPad : .decimalPad, identifier: "set-amount", language: language).focused($focused, equals: .amount)
                if let kind = measure.level {
                    StepperField(title: kind.label(language), name: kind.label(language), text: level, placeholder: suggestedLevel.map(\.inputText) ?? "—", step: kind.step,
                                 keyboard: .decimalPad, identifier: "set-level", language: language).focused($focused, equals: .level)
                }
            }
            if isNext, let bar, let load = weightValue, let loading = PlateLoading(total: load, bar: bar) {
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
                    }.pickerStyle(.segmented).labelsHidden().sensoryFeedback(.selection, trigger: rir)
                }
            }
            if let hold {
                Button {
                    if let seconds = amountValue, seconds >= 1, seconds <= 86400 { closeKeyboard(); hold(Int(seconds)) }
                } label: { Label(timerTitle, systemImage: "timer") }
                    .buttonStyle(.borderless).disabled(!validEntry).accessibilityIdentifier("start-hold")
            }
            // Always available. When something is missing, a tap leads to that field.
            Button(action: log) { WideButtonLabel(title: logTitle, systemImage: "checkmark") }
                .buttonStyle(.punch).accessibilityIdentifier("log-set")
                .ripples(when: isFresh)
                .sensoryFeedback(.error, trigger: rejections)
            if rejections > 0, !validEntry {
                Text(language.text("Enter a valid value: ", "Մուտքագրիր ճիշտ արժեք՝ ") + missingName)
                    .font(.subheadline).foregroundStyle(Color.caution).accessibilityIdentifier("missing-value")
            }
            if let round {
                Button { closeKeyboard(); round.log() } label: {
                    Label(language.text("Log the round · \(round.count) sets", "Գրանցել շրջանը · \(round.count) մոտեցում"), systemImage: "checkmark.circle")
                        .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }.buttonStyle(.borderless).accessibilityIdentifier("log-round")
            }
        }
        .padding(.vertical, 8)
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
        .onChange(of: measure.time) { old, new in
            closeKeyboard()
            // What was typed stays the same time.
            editedAmount = editedAmount.map { text in old.seconds(from: text).map(new.text) ?? text }
        }
        .onChange(of: draft) { _, draft in draftChanged?(draft) }
        // The menu gives the keyboard back to the field that was left for it, but only after it has closed.
        .task(id: chosenStyle) {
            guard chosenStyle != nil, (try? await Task.sleep(for: .milliseconds(600))) != nil, focused == nil else { return }
            closeKeyboard()
        }
    }

    private var draft: SetDraft {
        let typed = unit == .s ? editedAmount.map { text in measure.time.seconds(from: text)?.inputText ?? text } : editedAmount
        return SetDraft(weight: editedWeight, amount: typed, level: editedLevel, rir: rir, style: chosenStyle)
    }

    private var timerTitle: String {
        measure.time == .minutes ? language.text("Start timer", "Սկսել ժամանակաչափը") : language.text("Start hold timer", "Սկսել պահման ժամանակաչափը")
    }

    private var styleMenu: some View {
        Menu {
            Picker(language.text("Style", "Ձև"), selection: Binding(get: { currentStyle }, set: { chosenStyle = $0 })) {
                ForEach(SetStyle.options(for: unit), id: \.self) { Text($0.name(language)).tag($0) }
            }
        } label: {
            HStack(spacing: 4) {
                Text(currentStyle.name(language))
                Image(systemName: "chevron.up.chevron.down").imageScale(.small)
            }
            .font(.subheadline.weight(currentStyle == .standard ? .regular : .semibold))
            .foregroundStyle(currentStyle == .standard ? Color.secondaryText : .brand)
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .accessibilityLabel(language.text("Style", "Ձև")).accessibilityValue(currentStyle.name(language)).accessibilityIdentifier("set-style")
    }

    private var fieldLayout: AnyLayout {
        typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
    }

    private var title: String {
        if initial?.isDrop == true { return language.text("Drop set", "Drop-սեթ") }
        return total.map { language.text("Set \(index) of \($0)", "Մոտեցում \(index)/\($0)") } ?? language.text("Set", "Մոտեցում") + " \(index)"
    }

    /// Names the set, so it is clear which one a tap stores.
    private var logTitle: String {
        guard total != nil else { return language.text("Log set", "Գրանցել մոտեցումը") }
        if initial?.isDrop == true { return language.text("Log drop set", "Գրանցել drop-սեթը") }
        return language.text("Log set \(index)", "Գրանցել \(language.ordinal(index)) մոտեցումը")
    }

    private func closeKeyboard() {
        focused = nil
        UIApplication.shared.closeKeyboard()
    }

    private func log() {
        guard validEntry, let amountValue else {
            rejections += 1
            let missing = missingField
            // The same tap also leaves the field that was being edited, so the keyboard opens after it.
            Task { try? await Task.sleep(for: .milliseconds(100)); focused = missing }
            return
        }
        if save(weightValue, amountValue, rir, currentStyle, levelValue) { closeKeyboard() }
    }

    /// The first value to correct. An amount of one and a level of zero are always fine, so each check is about one value.
    private var missingField: Field {
        if !measure.accepts(weight: weightValue, amount: 1, level: 0) { return .weight }
        return measure.accepts(weight: weightValue, amount: amountValue, level: 0) ? .level : .amount
    }
    private var missingName: String {
        switch missingField {
        case .weight: language.kilogramUnit
        case .amount: measure.label(language)
        case .level: (measure.level ?? .level).label(language)
        }
    }
    private var validEntry: Bool { measure.accepts(weight: weightValue, amount: amountValue, level: levelValue) }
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
            if let style = planned.style.label(language) { Text(style).font(.subheadline).foregroundStyle(Color.secondaryText) }
            Spacer()
            Text(planned.load(language) ?? "—").foregroundStyle(Color.secondaryText)
                // Follows the weight when it changes, else the amount.
                .rollingNumber((planned.weight ?? 0) * 100_000 + (planned.amount ?? 0))
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(language.text("Opens this set for logging", "Բացում է մոտեցումը գրանցելու համար"))
    }
}

struct LoggedSetRow: View {
    let set: WorkoutSet
    let measure: SetMeasure
    let language: TrainingLanguage
    let index: Int
    /// Left out where the mark is a button of its own.
    var showsMark = true
    /// Holds the record of the running workout.
    var isRecord = false

    var body: some View {
        AdaptiveRow {
            if showsMark {
                Image(systemName: set.needsReview ? "questionmark.circle.fill" : "checkmark.circle.fill")
                    .foregroundStyle(set.needsReview ? Color.caution : .success).accessibilityHidden(true)
            }
            Text(set.isDrop ? "↓" : "\(index)").foregroundStyle(Color.secondaryText)
            if let style = set.style.label(language) { Text(style).font(.subheadline).foregroundStyle(Color.brand) }
            Spacer()
            if isRecord {
                Image(systemName: "trophy.fill").font(.subheadline).foregroundStyle(Color.recordGold)
                    .lands(ring: .recordGold) { set.isJustLogged }
                    .accessibilityLabel(language.text("Personal record", "Անձնական ռեկորդ"))
            }
            if set.needsReview {
                VStack(alignment: .trailing, spacing: 2) {
                    if let entry = set.originalEntry { Text(entry) }
                    Text(language.text("Needs review", "Ստուգել")).font(.caption).foregroundStyle(Color.caution)
                }
            } else {
                Text(measure.load(weight: set.weightKg, amount: set.amount ?? 0, level: set.level, language) ?? "").fontWeight(.medium).monospacedDigit()
            }
            if let rir = set.rir { Text("RIR \(rir)").font(.caption).foregroundStyle(Color.secondaryText) }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("logged-set")
    }
}

extension WorkoutSet {
    /// Whether something about this set may still answer the tap that logged it.
    var isJustLogged: Bool { loggedAt.map { Date().timeIntervalSince($0) < 0.7 } ?? false }
}

/// Exercises to choose from, by name or by tapping muscles. A new one can only be added when its name is unknown.
struct CatalogView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    var includesLibrary = true
    /// The exercise that the choice takes the place of. The list opens on its main muscle.
    let replaced: ExerciseDefinition?
    /// Whether the list starts with what to do next in the running workout.
    var suggestsNext = false
    let choose: (ExerciseDefinition) -> Void
    @State private var suggestions: (stage: NextExerciseSuggester.Stage, list: [NextExerciseSuggester.Suggestion])?
    @State private var filter: ExerciseFilter
    @State private var destination: TrainingDestination?
    @State private var creating = false

    init(store: WorkoutStore, language: TrainingLanguage, includesLibrary: Bool = true, replaced: ExerciseDefinition? = nil, suggestsNext: Bool = false, choose: @escaping (ExerciseDefinition) -> Void) {
        self.store = store
        self.language = language
        self.includesLibrary = includesLibrary
        self.replaced = replaced
        self.suggestsNext = suggestsNext
        self.choose = choose
        let muscle = replaced.flatMap { store.profile(for: $0.id) }?.primaryMuscles(order: MuscleNames.order).first
        _filter = State(initialValue: ExerciseFilter(muscles: muscle.map { [$0] } ?? []))
    }

    private var query: String { filter.query.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        let exercises = matching(filter)
        // A search also finds exercises of other muscles, after the ones of the chosen muscles.
        let others = query.isEmpty || filter.muscles.isEmpty ? [] : matching(ExerciseFilter(query: query)).filter { !exercises.contains($0) }
        List {
            // First, because the suggestions below leave with the choice of a muscle.
            if query.isEmpty { Section { MusclePicker(muscles: $filter.muscles, trained: roles, language: language) } }
            if query.isEmpty, filter.muscles.isEmpty, let suggestions, !suggestions.list.isEmpty {
                Section(language.text("Suggested next", "Առաջարկվող հաջորդը") + " · " + title(suggestions.stage)) {
                    ForEach(suggestions.list) { row($0.exercise, prefix: "suggested-", note: note($0.reason)) }
                }
            }
            RecentExercisesSection(exercises: store.recent(among: exercises + others), language: language) { row($0, prefix: "recent-exercise-") }
            if !exercises.isEmpty { Section(filter.libraryTitle(language)) { rows(exercises) } }
            if !others.isEmpty { Section(language.text("Other muscles", "Այլ մկաններ")) { rows(others) } }
            if exercises.isEmpty, others.isEmpty { ContentUnavailableView.search(text: filter.query) }
            if includesLibrary, !query.isEmpty, !(exercises + others).contains(where: { $0.isNamed(query) }) {
                Section {
                    Button { creating = true } label: { Label(language.text("Create “\(query)”", "Ստեղծել «\(query)»"), systemImage: "plus") }
                        .accessibilityIdentifier("create-exercise")
                } footer: { Text(language.text("Only if it isn't in the list.", "Միայն եթե ցանկում չկա։")) }
            }
        }
        .opensTraining($destination, store: store, language: language)
        .searchable(text: $filter.query, placement: .navigationBarDrawer(displayMode: .always), prompt: language.text("Search exercises", "Որոնել վարժություններ"))
        .navigationTitle(replaced?.name(language) ?? language.text("Exercises", "Վարժություններ")).navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $creating) { ExerciseEditor(store: store, exercise: nil, name: query, language: language, chosen: choose) }
        // Once, so the list does not reorder while it is read.
        .onAppear {
            guard suggestsNext, suggestions == nil, let session = store.active else { return }
            suggestions = store.nextSuggestions(for: session)
        }
    }

    private func title(_ stage: NextExerciseSuggester.Stage) -> String {
        switch stage {
        case .start: language.text("start of the workout", "մարզման սկիզբ")
        case .middle: language.text("middle of the workout", "մարզման կեսը")
        case .end: language.text("end of the workout", "մարզման ավարտ")
        }
    }

    private func note(_ reason: NextExerciseSuggester.Reason) -> String {
        switch reason {
        case .follows(let last): language.text("You usually do it after \(last.name(language))", "Սովորաբար անում ես «\(last.name(language))»-ից հետո")
        case .usualToday: language.text("Often in the same workout", "Հաճախ նույն մարզման մեջ է")
        case .bigWhileFresh: language.text("A big lift while you are fresh", "Ծանր վարժություն, քանի դեռ թարմ ես")
        case .lightFinisher: language.text("Light enough for the end", "Թեթև է՝ ավարտի համար")
        case .target(let muscle): language.text("Priority: ", "Առաջնահերթ՝ ") + MuscleNames.name(muscle, language)
        case .muscleNeeds(let muscle, let sets):
            language.text("\(MuscleNames.name(muscle, language)): \(sets) of \(NextExerciseSuggester.weeklyTarget) sets in 7 days",
                          "\(MuscleNames.name(muscle, language))՝ \(sets)/\(NextExerciseSuggester.weeklyTarget) մոտեցում 7 օրում")
        case .fitsToday: language.text("Fits today's workout", "Համապատասխանում է այսօրվա մարզմանը")
        }
    }

    private var roles: [String: Double] { replaced.flatMap { store.profile(for: $0.id) }.map { TrainingFocus([($0, 1)]).roles } ?? [:] }

    private func matching(_ filter: ExerciseFilter) -> [ExerciseDefinition] {
        store.exercises(matching: filter, includingLibrary: includesLibrary, language).filter { $0 != replaced }
    }

    private func rows(_ exercises: [ExerciseDefinition]) -> some View {
        ForEach(exercises) { row($0, prefix: "exercise-") }
    }

    private func row(_ exercise: ExerciseDefinition, prefix: String, note: String? = nil) -> some View {
        HStack(spacing: 4) {
            Button { choose(exercise) } label: {
                ExerciseRow(store: store, exercise: exercise, language: language, note: note)
                    .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityIdentifier(prefix + exercise.id)
            Button(language.text("About ", "Մանրամասն՝ ") + exercise.name(language), systemImage: "info.circle") { destination = .exercise(exercise) }
                .labelStyle(.iconOnly).font(.body).foregroundStyle(Color.brand)
                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()).buttonStyle(.borderless)
                .accessibilityIdentifier("about-exercise")
        }
    }
}

private extension ExerciseDefinition {
    func isNamed(_ name: String) -> Bool { [en, hy].contains { $0.localizedCaseInsensitiveCompare(name) == .orderedSame } }
}

struct ExerciseRow: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage

    /// Set where opening the exercise should grow from its picture.
    var zoom: Namespace.ID? = nil
    var zoomID: String? = nil
    /// Takes the place of the muscles.
    var note: String? = nil

    /// Main muscles, plus the unit when it is not plain repetitions.
    private var detail: String {
        let muscles = store.profiles[exercise.id]?.primaryMuscles(order: MuscleNames.order).map { MuscleNames.name($0, language) } ?? []
        let unit = exercise.unit == .reps && !muscles.isEmpty ? [] : [store.measure(of: exercise).label(language)]
        return ((muscles.isEmpty ? [] : [muscles.joined(separator: ", ")]) + unit).joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 14) {
            ExerciseThumbnail(name: store.picture(of: exercise.id)).zoomSource(zoomID ?? exercise.id, in: zoom)
            VStack(alignment: .leading, spacing: 3) {
                Text(exercise.name(language)).font(.body.weight(.medium)).foregroundStyle(Color.primary)
                Text(note ?? detail).font(.caption).foregroundStyle(Color.secondaryText)
            }
        }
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
        SetFormSheet(title: language.text("Edit set", "Խմբագրել մոտեցումը"), store: store, exercise: selection.exercise.definition,
                     index: selection.index, initial: selection.set, language: language) { weight, amount, rir, style, level in
            store.capturingError {
                store.edit(selection.workoutID) {
                    try $0.editSet(exerciseID: selection.exercise.id, setID: selection.set.id, weightKg: weight, amount: amount, rir: rir, style: style, level: level)
                }
            }
        }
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
            TextField(language.text("Notes", "Նշումներ"), text: $note, axis: .vertical).lineLimit(5...15).closesKeyboardOnTapOutside()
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
