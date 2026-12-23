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
    @State private var picking = false
    @State private var destination: TrainingDestination?
    @Environment(\.dismiss) private var dismiss

    private var hasChanges: Bool { draft != saved || !store.data.hasTrainingPreferences }

    var body: some View {
        Form {
            Section(language.text("Schedule", "Գրաֆիկ")) {
                LabeledContent(language.text("Days per week", "Օր՝ շաբաթական")) {
                    Picker(language.text("Days per week", "Օր՝ շաբաթական"), selection: $draft.days) {
                        ForEach(2...4, id: \.self) { Text("\($0)").tag($0) }
                        // The web app also accepts other numbers.
                        if !(2...4).contains(draft.days) { Text("\(draft.days)").tag(draft.days) }
                    }.pickerStyle(.segmented).fixedSize()
                }
                DatePicker(language.text("Program start", "Ծրագրի սկիզբ"), selection: $draft.start, displayedComponents: .date)
            }
            equipment
            priorities
            exclusions
        }
        .navigationTitle(language.text("Training preferences", "Նախընտրություններ"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button(language.text("Save", "Պահպանել")) { if store.updateData({ $0.setTrainingPreferences(draft) }) { dismiss() } }
                .disabled(!hasChanges).accessibilityIdentifier("save-preferences")
        }
        .opensTraining($destination, store: store, language: language)
        .sheet(isPresented: $picking) {
            ExercisePickerSheet(store: store, language: language) { exercise in
                draft.exclude(exercise.en)
                picking = false
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            saved = store.data.trainingPreferences
            draft = saved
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
            HStack(spacing: 8) {
                ForEach(TrainingPreferences.Priority.allCases, id: \.self) { priority in
                    ChoiceChip(title: priority.title(language), isSelected: draft.priorities.contains(priority), fills: true) { draft.toggle(priority) }
                }
            }.listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
        } header: {
            Text(language.text("Priority muscles", "Առաջնահերթ մկաններ"))
        } footer: {
            Text(language.text("Suggested workouts favour these.", "Առաջարկվող մարզումներում սրանք նախապատվություն ունեն։"))
        }
    }

    private var exclusions: some View {
        Section(language.text("Never suggest", "Երբեք չառաջարկել")) {
            ForEach(draft.excluded, id: \.self) { name in
                let exercise = store.catalog.first { $0.en.caseInsensitiveCompare(name) == .orderedSame || $0.hy.caseInsensitiveCompare(name) == .orderedSame }
                HStack(spacing: 12) {
                    if let exercise {
                        ExerciseButton(store: store, exercise: exercise, language: language, destination: $destination) { EmptyView() }
                    } else { Text(name); Spacer() }
                    Button(language.text("Remove ", "Հեռացնել՝ ") + (exercise?.name(language) ?? name), systemImage: "xmark") { draft.include(name) }
                        .labelStyle(.iconOnly).font(.footnote.bold()).foregroundStyle(Color.secondaryText)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()).buttonStyle(.borderless)
                }
            }
            Button(language.text("Add exercise", "Ավելացնել վարժություն"), systemImage: "plus") { picking = true }.accessibilityIdentifier("exclude-exercise")
        }
    }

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

private extension TrainingPreferences.Priority {
    func title(_ language: TrainingLanguage) -> String {
        switch self {
        case .chest: language.text("Chest", "Կուրծք")
        case .back: language.text("Back", "Մեջք")
        case .calves: language.text("Calves", "Սրունք")
        }
    }
}
