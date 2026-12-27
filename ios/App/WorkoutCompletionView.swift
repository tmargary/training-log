import SwiftUI
import UniformTypeIdentifiers
import TrainingCore

@MainActor
struct WorkoutCompletionView: View {
    let store: WorkoutStore
    let workout: WorkoutSession
    let language: TrainingLanguage
    let done: () -> Void
    @State private var result: WorkoutCompletion?
    @State private var error: String?
    @State private var document: BackupDocument?
    @State private var exporting = false
    @State private var revealed = false
    /// Set while the ring of the finished workout covers the summary.
    @State private var momentSeconds = Self.finishSeconds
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
        .overlay {
            if let momentSeconds {
                FinishMoment(content: .init(sets: loggedExercises.map { $0.sets.count(where: \.isLogged) }, volume: volume, minutes: workout.durationMinutes ?? 0),
                             seconds: momentSeconds, language: language) { self.momentSeconds = nil }
            }
        }
        // The ring has its own haptic and sound. A record is celebrated after it.
        .sensoryFeedback(.success, trigger: revealed) { _, _ in Self.finishSeconds == nil || result?.records.isEmpty == false }
        .onChange(of: revealed) { if Self.finishSeconds == nil { SoundEffect.workoutDone.play() } }
        .opensTraining($destination, store: store, language: language)
        .navigationTitle(language.text("Workout complete", "Մարզումն ավարտված է"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // An empty bar would take no space, and the summary would move when the ring leaves.
            ToolbarItem(placement: .principal) {
                Text(language.text("Workout complete", "Մարզումն ավարտված է")).font(.headline).opacity(momentSeconds == nil ? 1 : 0)
            }
            if momentSeconds == nil { ToolbarItem(placement: .confirmationAction) { Button(language.text("Done", "Պատրաստ է"), action: done).accessibilityIdentifier("completion-done") } }
        }
        .task {
            let snapshot = store.data
            do { result = try await inBackground { try SharedTrainingDashboard().completion(data: snapshot, workout: workout) } }
            catch { self.error = error.userMessage }
        }
        .task(id: result != nil && momentSeconds == nil) {
            // Lets the previous best appear first, so the number visibly climbs to the new record.
            guard result != nil, momentSeconds == nil, (try? await Task.sleep(for: .milliseconds(250))) != nil else { return }
            revealed = true
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "training-workout-" + MetricService.day(workout.startedAt)) { response in
            if case .failure(let error) = response { self.error = error.userMessage }
        }
    }

    /// Left out with Reduce Motion, for VoiceOver, which reads the summary at once, and in UI tests that do not ask for it.
    private static var finishSeconds: Double? {
        if UITestSupport.isActive { return UITestSupport.finishSeconds }
        return UIAccessibility.isReduceMotionEnabled || UIAccessibility.isVoiceOverRunning ? nil : 1.2
    }

    private var volume: Double { result?.volume ?? WorkoutLogging().volume(workout) }

    private var loggedExercises: [WorkoutExercise] {
        workout.trainedExercises
    }

    private func exerciseSection(_ exercise: WorkoutExercise) -> some View {
        Section {
            ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                if set.isLogged { LoggedSetRow(set: set, unit: exercise.definition.unit, language: language, index: index + 1) }
            }
        } header: { ExerciseHeader(store: store, exercise: exercise.definition, language: language) }
    }
}
