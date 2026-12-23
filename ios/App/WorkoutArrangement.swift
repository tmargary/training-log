import SwiftUI
import TrainingCore

/// All exercises of the workout in a list to drag and delete. Nothing changes until it is saved.
struct ArrangeExercisesSheet: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var exercises: [WorkoutExercise]
    @Environment(\.dismiss) private var dismiss

    init(store: WorkoutStore, exercises: [WorkoutExercise], language: TrainingLanguage) {
        self.store = store
        self.language = language
        _exercises = State(initialValue: exercises)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(exercises) { exercise in
                        HStack(spacing: 14) {
                            ExerciseThumbnail(name: store.profile(for: exercise.definition.id)?.frames.first, side: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(exercise.definition.name(language)).font(.subheadline.weight(.semibold))
                                Text(language.sets(exercise.sets.count) + (exercise.groupID == nil ? "" : " · " + language.text("Superset", "Սուպերսեթ")))
                                    .font(.caption).foregroundStyle(Color.secondaryText)
                            }
                        }
                        // Logged sets are only removed on purpose, from the exercise's own menu.
                        .deleteDisabled(exercise.sets.contains(where: \.isLogged))
                    }
                    .onMove { exercises.move(fromOffsets: $0, toOffset: $1) }
                    .onDelete { exercises.remove(atOffsets: $0) }
                } footer: { Text(language.text("Moving superset exercises apart splits the superset.", "Սուպերսեթի վարժություններն իրարից հեռացնելը բաժանում է այն։")) }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle(language.text("Reorder exercises", "Դասավորել վարժությունները")).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Չեղարկել")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Պահպանել"), action: save).accessibilityIdentifier("save-order") }
            }
        }
    }

    private func save() {
        let order = exercises.map(\.id)
        let saved = store.change { session in
            for removed in session.exercises.map(\.id) where !order.contains(removed) { try session.removeExercise(removed) }
            try session.arrangeExercises(order)
        }
        if saved { dismiss() }
    }
}

/// Chooses the rest of one exercise for this workout.
struct RestLengthSheet: View {
    @State var seconds: Int
    /// The exercise belongs to a superset, which rests once per round.
    let isShared: Bool
    let language: TrainingLanguage
    let save: (Int) -> Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Stepper(value: $seconds, in: WorkoutExercise.restRange, step: 15) {
                    Text(language.clock(seconds)).font(.system(.largeTitle, design: .rounded).bold()).rollingNumber(Double(seconds))
                        .accessibilityIdentifier("rest-length")
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], spacing: 8) {
                    ForEach([60, 90, 120, 150, 180, 240], id: \.self) { choice in
                        ChoiceChip(title: language.clock(choice), isSelected: seconds == choice, fills: true) { seconds = choice }
                    }
                }
                Text(isShared ? language.text("Used after every round of the superset, in this workout.", "Օգտագործվում է սուպերսեթի յուրաքանչյուր շրջանից հետո՝ այս մարզման ընթացքում։")
                     : language.text("Used after every set of this exercise, in this workout.", "Օգտագործվում է այս վարժության յուրաքանչյուր մոտեցումից հետո՝ այս մարզման ընթացքում։"))
                    .font(.footnote).foregroundStyle(Color.secondaryText).frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 0)
            }
            .padding(20)
            .navigationTitle(language.text("Rest between sets", "Հանգիստ մոտեցումների միջև")).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Չեղարկել")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(language.text("Save", "Պահպանել")) { if save(seconds) { dismiss() } }.accessibilityIdentifier("save-rest")
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
