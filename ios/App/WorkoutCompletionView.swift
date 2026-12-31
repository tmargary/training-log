import SwiftUI
import UniformTypeIdentifiers
import TrainingCore

@MainActor
struct WorkoutCompletionView: View {
    let store: WorkoutStore
    let workout: WorkoutSession
    /// True while the ring of the finished workout covers the summary.
    let isCovered: Bool
    let language: TrainingLanguage
    let done: () -> Void
    @State private var result: WorkoutCompletion?
    @State private var error: String?
    @State private var document: BackupDocument?
    @State private var exporting = false
    @State private var revealed = false
    @State private var destination: TrainingDestination?
    @ScaledMetric(relativeTo: .largeTitle) private var heroSize = 52.0

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Label(language.text("Workout saved", "Մարզումը պահպանված է"), systemImage: "checkmark.seal.fill").foregroundStyle(Color.brand).font(.headline)
                        .symbolEffect(.bounce, value: revealed)
                    if let record = result?.records.first {
                        Text(language.text("New personal record", "Նոր անձնական ռեկորդ")).font(.headline)
                        Text(language.kilograms(revealed ? record.now : record.prev, digits: 1)).font(.system(size: heroSize, weight: .bold, design: .rounded))
                            .rollingNumber(revealed ? record.now : record.prev)
                        Text("\(workout.name(of: record.ex, language)) · e1RM \(language.percent(record.pct))").foregroundStyle(Color.secondaryText)
                    } else if workout.isStretching {
                        Text(language.text("Stretching", "Ձգումներ")).font(.system(.largeTitle, design: .rounded).bold())
                    } else {
                        Text(language.kilograms(volume, digits: 0))
                            .font(.system(.largeTitle, design: .rounded).bold())
                        Text(language.text("Total volume", "Ընդհանուր ծավալ")).foregroundStyle(Color.secondaryText)
                    }
                    AdaptiveRow {
                        Label(language.sets(workout.loggedSets), systemImage: "checkmark.circle")
                        Spacer()
                        Label(language.minutes(workout.durationMinutes ?? 0), systemImage: "clock")
                    }.font(.subheadline)
                }
                .padding(.vertical, 10)
                .motion(Motion.enter, value: result == nil)
            }
            .listRowBackground(HeroBackground())
            if let result {
                Section(language.text("Progress", "Առաջընթաց")) {
                    if let change = result.volumeChange { LabeledContent(language.text("Volume change", "Ծավալի փոփոխություն"), value: language.percent(change)) }
                    if let completed = result.completed, let target = result.target {
                        LabeledContent(language.text("Weekly workouts", "Շաբաթական մարզումներ"), value: "\(completed)/\(target)")
                    }
                    if let streak = result.streak { LabeledContent(language.text("Weekly streak", "Հաջորդական շաբաթներ"), value: String(streak)) }
                    if result.records.isEmpty { Text(language.text("Workout recorded successfully.", "Մարզումը հաջողությամբ գրանցված է։")).font(.caption).foregroundStyle(Color.secondaryText) }
                    ForEach(Array(result.records.enumerated()), id: \.offset) { _, record in
                        RecordRow(store: store, workout: workout, record: record, language: language, destination: $destination)
                    }
                }
                if !result.roles.isEmpty {
                    Section(language.text("Muscles trained", "Մարզված մկաններ")) { 
                        // The shared rules count a main muscle as 1 and an assisting one as 0.5.
                        MuscleExplorer(store: store, values: result.roles.mapValues { $0 * 2 }, workouts: [workout], style: .roles, language: language, destination: $destination).padding(.vertical, 6).growsDownward()
                    }
                }
            }
            ForEach(loggedExercises) { exercise in exerciseSection(exercise) }
            Section {
                Button(language.text("Export this workout", "Արտահանել այս մարզումը"), systemImage: "square.and.arrow.up") {
                    do {
                        document = BackupDocument(bytes: try BackupService().exportWeb(TrainingData(workouts: [workout])))
                        exporting = true
                    } catch { self.error = error.userMessage }
                }.accessibilityIdentifier("export-workout")
                if let error { Text(error).font(.caption).foregroundStyle(Color.secondaryText) }
            }
        }
        .overlay { if revealed, result?.records.isEmpty == false { CelebrationBurst() } }
        // The ring has its own haptic and sound. A record is celebrated after it.
        .sensoryFeedback(.success, trigger: revealed) { _, _ in FinishMoment.usualSeconds == nil || result?.records.isEmpty == false }
        .onChange(of: revealed) { if FinishMoment.usualSeconds == nil { SoundEffect.workoutDone.play() } }
        .opensTraining($destination, store: store, language: language)
        .navigationTitle(language.text("Workout complete", "Մարզումն ավարտված է"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // An empty bar would take no space, and the summary would move when the ring leaves.
            ToolbarItem(placement: .principal) {
                Text(language.text("Workout complete", "Մարզումն ավարտված է")).font(.headline).opacity(isCovered ? 0 : 1)
            }
            if !isCovered { ToolbarItem(placement: .confirmationAction) { Button(language.text("Done", "Պատրաստ է"), action: done).accessibilityIdentifier("completion-done") } }
        }
        .task {
            let snapshot = store.data
            do { result = try await inBackground { try SharedTrainingDashboard().completion(data: snapshot, workout: workout) } }
            catch { self.error = error.userMessage }
        }
        .task(id: result != nil && !isCovered) {
            // Lets the previous best appear first, so the number visibly climbs to the new record.
            guard result != nil, !isCovered, (try? await Task.sleep(for: .milliseconds(250))) != nil else { return }
            revealed = true
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "training-workout-" + MetricService.day(workout.startedAt)) { response in
            if case .failure(let error) = response { self.error = error.userMessage }
        }
    }

    private var volume: Double { result?.volume ?? WorkoutLogging().volume(workout) }

    private var loggedExercises: [WorkoutExercise] {
        workout.trainedExercises
    }

    private func exerciseSection(_ exercise: WorkoutExercise) -> some View {
        Section {
            ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                if set.isLogged { LoggedSetRow(set: set, measure: store.measure(of: exercise.definition), language: language, index: index + 1) }
            }
        } header: { ExerciseHeader(store: store, exercise: exercise.definition, language: language) }
    }
}
