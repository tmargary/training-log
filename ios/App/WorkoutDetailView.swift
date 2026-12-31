import SwiftUI
import TrainingCore

/// A finished workout: totals, records, trained muscles and every set.
@MainActor
struct WorkoutDetailView: View {
    let store: WorkoutStore
    let workoutID: UUID
    let language: TrainingLanguage
    @State private var completion: WorkoutCompletion?
    @State private var heartRate: (average: Int, highest: Int)?
    @State private var editing: SetSelection?
    @State private var correcting: WorkoutExercise?
    @State private var deleting = false
    @State private var amending = false
    @State private var destination: TrainingDestination?
    @Environment(\.dismiss) private var dismiss

    private var workout: WorkoutSession? { store.workouts.first { $0.id == workoutID } }

    var body: some View {
        List {
            if let workout {
                let focus = store.focus(of: workout)
                Section { summary(workout, focus) }.listRowBackground(HeroBackground())
                if let completion, !completion.records.isEmpty || completion.volumeChange != nil { progress(completion, workout) }
                if !focus.isEmpty {
                    Section(language.text("Muscles trained", "Մարզված մկաններ")) {
                        MuscleExplorer(store: store, values: focus.roles, workouts: [workout], style: .roles, language: language, destination: $destination).padding(.vertical, 6).growsDownward()
                    }
                }
                ForEach(workout.trainedExercises) { exerciseSection($0, in: workout) }
                Section { note(workout.note, title: language.text("Workout notes", "Մարզման նշումներ"), workout: workout) }
                Section {
                    if store.active == nil {
                        Button(language.text("Repeat this workout", "Կրկնել այս մարզումը"), systemImage: "arrow.counterclockwise") {
                            if store.startRepeating(workout) { WorkoutSessionModel.shared.request = .show }
                        }.accessibilityIdentifier("repeat-this-workout")
                    }
                    Button(language.text("Delete workout", "Ջնջել մարզումը"), systemImage: "trash", role: .destructive) { deleting = true }.foregroundStyle(.red)
                }
            }
        }
        .opensTraining($destination, store: store, language: language)
        .navigationTitle(language.text("Workout", "Մարզում"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let workout {
                Menu {
                    ShareLink(item: workout.shareText(language, store: store)) { Label(language.text("Share as text", "Կիսվել որպես տեքստ"), systemImage: "text.alignleft") }
                    ExportLink(title: language.text("Export file", "Արտահանել ֆայլը"), file: .workout(workout))
                } label: { Label(language.text("Share", "Կիսվել"), systemImage: "square.and.arrow.up") }.accessibilityIdentifier("share-workout")
            }
            Button(language.text("Edit", "Խմբագրել")) { amending = true }.accessibilityIdentifier("edit-workout")
        }
        .sheet(isPresented: $amending) {
            if let workout, let amendment = try? WorkoutAmendment(workout) {
                WorkoutAmendmentView(store: store, amendment: amendment, language: language)
            }
        }
        .correctsExercise($correcting, in: workoutID, store: store, language: language)
        .sheet(item: $editing) { SetEditingView(store: store, selection: $0, language: language) }
        .motion(Motion.enter, value: store.workouts)
        .motion(Motion.enter, value: completion == nil)
        .task(id: store.data) {
            guard let workout else { return }
            let data = store.data
            // Records and changes are extra: without them the workout is still complete.
            completion = try? await inBackground { try SharedTrainingDashboard().completion(data: data, workout: workout) }
        }
        .task(id: workout?.finishedAt) {
            guard let workout, let end = workout.finishedAt else { return }
            heartRate = await HealthSync.heartRate(from: workout.startedAt, to: end)
        }
        .confirmsWorkoutDeletion(language, isPresented: $deleting) { store.delete(workoutID); if store.errorMessage == nil { dismiss() } }
    }

    private func summary(_ workout: WorkoutSession, _ focus: TrainingFocus) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(workout.startedAt, format: .dateTime.weekday(.wide).day().month(.wide).year().hour().minute()).font(.subheadline).foregroundStyle(Color.secondaryText)
                Text(store.title(of: workout, language)).font(.title.bold())
                if let muscles = focus.focus(language) { Text(muscles) }
            }
            AdaptiveRow {
                metric("\(workout.loggedSets)", language.text("Sets", "Մոտեցումներ"))
                metric(language.number(WorkoutLogging().volume(workout), digits: 0), language.text("Volume · kg", "Ծավալ · կգ"))
                if let minutes = workout.durationMinutes, minutes > 0 { metric("\(minutes)", language.text("Minutes", "Րոպե")) }
            }
            if let heartRate {
                Label(language.text("Heart rate: \(heartRate.average) average, \(heartRate.highest) highest", "Սրտի զարկ՝ միջինը \(heartRate.average), առավելագույնը \(heartRate.highest)"),
                      systemImage: "heart.fill").font(.subheadline)
            }
        }.padding(.vertical, 8)
    }

    private func metric(_ value: String, _ title: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(.title2, design: .rounded).bold()).monospacedDigit()
            Text(title).font(.caption).foregroundStyle(Color.secondaryText)
        }.frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
    }

    private func progress(_ completion: WorkoutCompletion, _ workout: WorkoutSession) -> some View {
        Section(language.text("Progress", "Առաջընթաց")) {
            ForEach(Array(completion.records.enumerated()), id: \.offset) { _, record in
                RecordRow(store: store, workout: workout, record: record, language: language, destination: $destination)
            }
            if let change = completion.volumeChange {
                LabeledContent(language.text("Volume change", "Ծավալի փոփոխություն"), value: language.percent(change))
            }
        }
    }

    private func exerciseSection(_ exercise: WorkoutExercise, in workout: WorkoutSession) -> some View {
        Section {
            ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                if set.isLogged {
                    let selection = SetSelection(workoutID: workout.id, exercise: exercise, set: set, index: index + 1)
                    Button { editing = selection } label: {
                        LoggedSetRow(set: set, measure: store.measure(of: exercise.definition), language: language, index: index + 1)
                    }.buttonStyle(.plain)
                    .rowActions(language, edit: { editing = selection },
                                duplicate: set.needsReview ? nil : { store.edit(workout.id) { _ = try $0.duplicateSet(exerciseID: exercise.id, setID: set.id) } },
                                delete: { remove(set, from: exercise, in: workout) })
                }
            }
            note(exercise.note, title: language.text("Exercise notes", "Վարժության նշումներ"), workout: workout, exerciseID: exercise.id)
        } header: {
            HStack {
                ExerciseHeader(store: store, exercise: exercise.definition, language: language)
                Spacer(minLength: 0)
                ChangeExerciseButton(exercise: exercise.definition, language: language) { correcting = exercise }
            }
        }
    }

    private func note(_ note: String?, title: String, workout: WorkoutSession, exerciseID: UUID? = nil) -> some View {
        NavigationLink { WorkoutNoteEditor(store: store, workoutID: workout.id, exerciseID: exerciseID, language: language) } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline).foregroundStyle(Color.secondaryText)
                if let note, !note.isEmpty { Text(note) }
            }
        }
    }

    /// A finished workout needs at least one set, so removing the last one means deleting the workout.
    private func remove(_ set: WorkoutSet, from exercise: WorkoutExercise, in workout: WorkoutSession) {
        if workout.loggedSets == 1 { deleting = true }
        else { store.edit(workout.id) { try $0.removeSet(exerciseID: exercise.id, setID: set.id) } }
    }
}

/// A personal record that opens its exercise.
struct RecordRow: View {
    let store: WorkoutStore
    let workout: WorkoutSession
    let record: WorkoutCompletion.Record
    let language: TrainingLanguage
    @Binding var destination: TrainingDestination?

    var body: some View {
        if let exercise = workout.exercises.first(where: { $0.definition.id == record.ex })?.definition {
            ExerciseButton(store: store, exercise: exercise, language: language, destination: $destination) { improvement }
        } else {
            VStack(alignment: .leading, spacing: 2) { Text(record.ex).font(.subheadline.weight(.semibold)); improvement }
        }
    }

    private var improvement: some View {
        HStack(spacing: 6) {
            Image(systemName: "trophy.fill").font(.caption).foregroundStyle(Color.caution).accessibilityLabel(language.text("Personal record", "Անձնական ռեկորդ"))
            Text([record.style?.label(language), record.improvement(language)].compactMap { $0 }.joined(separator: " · ")).font(.subheadline).foregroundStyle(Color.brand)
        }
    }
}

extension WorkoutSession {
    func name(of exerciseID: String, _ language: TrainingLanguage) -> String {
        exercises.first { $0.definition.id == exerciseID }?.definition.name(language) ?? exerciseID
    }
}

extension WorkoutCompletion.Record {
    /// Estimated maximum before and after, such as `70 → 72.5 kg · +3.6%`.
    func improvement(_ language: TrainingLanguage) -> String {
        "\(language.number(prev, digits: 1)) → \(language.kilograms(now, digits: 1)) · \(language.percent(pct))"
    }
}
