import SwiftUI
import TrainingCore

/// Choices that shape suggested workouts and routines.
@MainActor
struct TrainingPreferencesView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var saved = TrainingPreferences()
    @State private var draft = TrainingPreferences()
    @State private var loaded = false
    @State private var picking: ExerciseList?
    @State private var isDeletingAnswers = false
    @State private var destination: TrainingDestination?
    @Environment(\.dismiss) private var dismiss

    private enum ExerciseList: String, Identifiable {
        case favorite, excluded
        var id: Self { self }
    }

    private var hasChanges: Bool { draft != saved || !store.data.hasTrainingPreferences }

    var body: some View {
        Form {
            goal
            Section(language.text("Schedule", "Գրաֆիկ")) {
                LabeledContent(language.text("Days per week", "Օր՝ շաբաթական")) {
                    Picker(language.text("Days per week", "Օր՝ շաբաթական"), selection: $draft.days) {
                        ForEach(2...4, id: \.self) { Text("\($0)").tag($0) }
                        // The web app also accepts other numbers.
                        if !(2...4).contains(draft.days) { Text("\(draft.days)").tag(draft.days) }
                    }.pickerStyle(.segmented).fixedSize()
                }
                Picker(language.text("Workout length", "Մարզման տևողություն"), selection: $draft.minutes) {
                    ForEach(TrainingPreferences.minuteChoices(including: draft.minutes), id: \.self) { Text(language.minutes($0)).tag($0) }
                }.accessibilityIdentifier("workout-length")
                Picker(language.text("Program length", "Ծրագրի տևողություն"), selection: $draft.duration) {
                    Text(language.text("No end date", "Առանց ավարտի")).tag("")
                    ForEach(TrainingPreferences.weekChoices, id: \.self) { Text(language.text("\($0) weeks", "\($0) շաբաթ")).tag(String($0)) }
                    // A date or other words typed earlier.
                    if !saved.duration.isEmpty, !TrainingPreferences.weekChoices.map(String.init).contains(saved.duration) { Text(saved.duration).tag(saved.duration) }
                }
                DatePicker(language.text("Program start", "Ծրագրի սկիզբ"), selection: $draft.start, displayedComponents: .date)
            }
            equipment
            priorities
            favorites
            exclusions
            if !store.data.replacements.isEmpty { replacements }
            figure
            if !store.data.unusedAnswers.isEmpty { oldAnswers }
        }
        .navigationTitle(language.text("Training preferences", "Նախընտրություններ"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button(language.text("Save", "Պահպանել")) { if store.updateData({ $0.setTrainingPreferences(draft) }) { dismiss() } }
                .disabled(!hasChanges).accessibilityIdentifier("save-preferences")
        }
        .opensTraining($destination, store: store, language: language)
        .sheet(item: $picking) { list in
            ExercisePickerSheet(store: store, language: language, includesLibrary: false) { exercise in
                switch list {
                case .favorite: draft.favor(exercise.en)
                case .excluded: draft.exclude(exercise.en)
                }
                picking = nil
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            saved = store.data.trainingPreferences
            saved.adoptExclusions(from: exerciseNames)
            draft = saved
        }
    }

    private var goal: some View {
        Section {
            Picker(language.text("Goal", "Նպատակ"), selection: $draft.goal) {
                Text(language.text("Muscle", "Մկանային զանգված")).tag(TrainingPreferences.Goal.muscle)
                Text(language.text("Strength", "Ուժ")).tag(TrainingPreferences.Goal.strength)
            }.pickerStyle(.segmented)
        } header: {
            Text(language.text("Goal", "Նպատակ"))
        } footer: {
            Text(draft.goal == .strength
                 ? language.text("Main lifts use 5–8 reps with 3 minutes of rest.", "Հիմնական վարժությունները՝ 5–8 կրկնություն, 3 րոպե հանգիստ։")
                 : language.text("Most exercises use 8 or more reps with shorter rest.", "Վարժությունների մեծ մասը՝ 8 և ավելի կրկնություն, ավելի կարճ հանգիստ։"))
        }
    }

    private var equipment: some View {
        Section(language.text("Equipment", "Սարքավորումներ")) {
            ForEach(TrainingPreferences.Equipment.allCases, id: \.self) { option in
                choice(option.title(language), isSelected: draft.equipment == option.rawValue) { draft.equipment = option.rawValue }
                    .accessibilityIdentifier("equipment-\(option)")
            }
            // Words typed in the web app or the profile stay available until another choice is saved.
            if TrainingPreferences.Equipment(rawValue: saved.equipment) == nil {
                choice(saved.equipment, isSelected: draft.equipment == saved.equipment) { draft.equipment = saved.equipment }
            }
        }
    }

    private var priorities: some View {
        Section {
            VStack(spacing: 8) {
                MuscleFigures(values: Dictionary(draft.priorities.flatMap(\.regions).map { ($0, 1.0) }) { first, _ in first }, target: 1, language: language) { muscle in
                    if let priority = TrainingPreferences.Priority(tapped: muscle) { draft.toggle(priority) }
                }
                // A fixed height, so that the figure keeps its size when the names appear.
                .frame(maxWidth: .infinity).frame(height: 230)
                if !draft.priorities.isEmpty {
                    Text(TrainingPreferences.Priority.allCases.filter(draft.priorities.contains).map { $0.title(language) }.joined(separator: ", "))
                        .font(.subheadline.weight(.semibold)).accessibilityIdentifier("chosen-priorities")
                }
            }
            .padding(.vertical, 4)
            .sensoryFeedback(.selection, trigger: draft.priorities)
        } header: {
            Text(language.text("Priority muscles", "Առաջնահերթ մկաններ"))
        } footer: {
            Text(language.text("Tap the body. Suggested workouts put these first.", "Հպիր մարմնին։ Առաջարկվող մարզումներում սրանք առաջինն են։"))
        }
    }

    private var favorites: some View {
        exercises(.favorite, draft.favorites, title: language.text("Favorite exercises", "Սիրելի վարժություններ"),
                  footer: language.text("Chosen first when their muscles are rested.", "Ընտրվում են առաջինը, երբ դրանց մկանները հանգստացած են։")) { draft.unfavor($0) }
    }

    private var exclusions: some View {
        exercises(.excluded, draft.excluded, title: language.text("Never suggest", "Երբեք չառաջարկել")) { draft.include($0) }
    }

    private func exercises(_ list: ExerciseList, _ names: [String], title: String, footer: String? = nil, remove: @escaping (String) -> Void) -> some View {
        Section {
            ForEach(names, id: \.self) { name in
                let exercise = store.catalog.first { $0.en.caseInsensitiveCompare(name) == .orderedSame || $0.hy.caseInsensitiveCompare(name) == .orderedSame }
                HStack(spacing: 12) {
                    if let exercise {
                        ExerciseButton(store: store, exercise: exercise, language: language, destination: $destination) { EmptyView() }
                    } else { Text(name); Spacer() }
                    Button(language.text("Remove ", "Հեռացնել՝ ") + (exercise?.name(language) ?? name), systemImage: "xmark") { remove(name) }
                        .labelStyle(.iconOnly).font(.footnote.bold()).foregroundStyle(Color.secondaryText)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()).buttonStyle(.borderless)
                }
            }
            Button(language.text("Add exercise", "Ավելացնել վարժություն"), systemImage: "plus") { picking = list }.accessibilityIdentifier("add-\(list.rawValue)")
        } header: { Text(title) } footer: { if let footer { Text(footer) } }
    }

    /// Chosen while replacing an exercise in a workout. These are stored at once, like there.
    private var replacements: some View {
        Section(language.text("Replaced in routines", "Փոխարինված պատրաստի մարզումներում")) {
            ForEach(store.data.replacements.sorted { $0.key < $1.key }, id: \.key) { planned, chosen in
                LabeledContent {
                    Button(language.text("Remove", "Հեռացնել"), systemImage: "xmark") { store.updateData { $0.removeReplacement(of: planned) } }
                        .labelStyle(.iconOnly).font(.footnote.bold()).foregroundStyle(Color.secondaryText)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()).buttonStyle(.borderless)
                } label: {
                    Text(store.exercise(planned)?.name(language) ?? planned).font(.caption).foregroundStyle(Color.secondaryText)
                    Text(store.exercise(chosen)?.name(language) ?? chosen)
                }
            }
        }
    }

    private var figure: some View {
        Section(language.text("Body map", "Մարմնի քարտեզ")) {
            Picker(language.text("Figure", "Պատկեր"), selection: $draft.figure) {
                Text(language.text("Male", "Տղամարդ")).tag(TrainingPreferences.Figure.male)
                Text(language.text("Female", "Կին")).tag(TrainingPreferences.Figure.female)
            }.pickerStyle(.segmented)
        }
    }

    /// The former profile page asked for more than the app uses.
    private var oldAnswers: some View {
        Section {
            Button(language.text("Delete old profile answers", "Ջնջել պրոֆիլի հին պատասխանները"), role: .destructive) { isDeletingAnswers = true }
                .accessibilityIdentifier("delete-old-answers")
                .confirmationDialog(language.text("Delete old profile answers?", "Ջնջե՞լ պրոֆիլի հին պատասխանները"), isPresented: $isDeletingAnswers, titleVisibility: .visible) {
                    Button(language.text("Delete answers", "Ջնջել պատասխանները"), role: .destructive) {
                        store.updateData { $0.deleteUnusedAnswers(exerciseNames: exerciseNames) }
                    }
                }
        } footer: {
            Text(language.text("Such as age, sleep or health. Nothing in the app uses them.", "Օրինակ՝ տարիքը, քունը կամ առողջությունը։ Հավելվածը դրանք չի օգտագործում։"))
        }
    }

    private var exerciseNames: [String] { store.catalog.flatMap { [$0.en, $0.hy] } }

    private func choice(_ title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).foregroundStyle(Color.primary).multilineTextAlignment(.leading)
                Spacer()
                if isSelected { Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Color.brand) }
            }.contentShape(Rectangle())
        }.accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private extension TrainingPreferences.Equipment {
    func title(_ language: TrainingLanguage) -> String {
        switch self {
        case .gym: language.text("Full gym", "Մարզասրահ")
        case .dumbbellsAndBench: language.text("Dumbbells and a bench", "Հանտելներ և նստարան")
        case .dumbbells: language.text("Dumbbells only", "Միայն հանտելներ")
        case .bodyweight: language.text("No equipment", "Առանց սարքավորումների")
        }
    }
}

extension TrainingPreferences.Priority {
    /// What the group covers on the body: its muscles and the narrow ones that count with them.
    var regions: [String] {
        let neighbours: [String] = switch self {
        case .back: ["upperTraps", "lowerBack"]
        case .arms: ["forearms"]
        case .legs: ["adductors"]
        default: []
        }
        return muscles + neighbours
    }

    /// The group of a muscle on the body.
    init?(tapped muscle: String) {
        guard let priority = Self.allCases.first(where: { $0.regions.contains(muscle) }) else { return nil }
        self = priority
    }

    func title(_ language: TrainingLanguage) -> String {
        switch self {
        case .chest: language.text("Chest", "Կուրծք")
        case .back: language.text("Back", "Մեջք")
        case .shoulders: language.text("Shoulders", "Ուսեր")
        case .arms: language.text("Arms", "Ձեռքեր")
        case .core: language.text("Core", "Կորիզ")
        case .glutes: language.text("Glutes", "Հետույք")
        case .legs: language.text("Legs", "Ոտքեր")
        case .calves: language.text("Calves", "Սրունք")
        }
    }
}
