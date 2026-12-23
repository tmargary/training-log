import SwiftUI
import UniformTypeIdentifiers
import TrainingCore

@MainActor
struct WorkoutCompletionView: View {
    @ObservedObject var store: WorkoutStore
    let workout: WorkoutSession
    let language: TrainingLanguage
    let done: () -> Void
    @State private var result: WorkoutCompletion?
    @State private var error: String?
    @State private var document: BackupDocument?
    @State private var exporting = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Label(language.text("Workout saved", "Մարզումը պահպանված է"), systemImage: "checkmark.seal.fill").foregroundStyle(Color.brand).font(.headline)
                    if let record = result?.records.first {
                        Text(language.text("New personal record", "Նոր անձնական ռեկորդ")).font(.headline)
                        Text(kilograms(record.now, digits: 1)).font(.system(.largeTitle, design: .rounded).bold())
                        Text("\(name(record.ex)) · e1RM \(percent(record.pct))").foregroundStyle(Color.secondaryText)
                    } else {
                        Text(kilograms(volume, digits: 0))
                            .font(.system(.largeTitle, design: .rounded).bold())
                        Text(language.text("Total volume", "Ընդհանուր ծավալ")).foregroundStyle(Color.secondaryText)
                    }
                    AdaptiveRow {
                        Label("\(workout.loggedSets) " + language.text("sets", "մոտեցում"), systemImage: "checkmark.circle")
                        Spacer()
                        Label("\(minutes) " + language.text("min", "րոպե"), systemImage: "clock")
                    }.font(.subheadline)
                }.padding(.vertical, 10)
            }
            if let result {
                Section(language.text("Progress", "Առաջընթաց")) {
                    if let change = result.volumeChange { LabeledContent(language.text("Volume change", "Ծավալի փոփոխություն"), value: percent(change)) }
                    if let completed = result.completed, let target = result.target {
                        LabeledContent(language.text("Weekly workouts", "Շաբաթական մարզումներ"), value: "\(completed)/\(target)")
                    }
                    if let streak = result.streak { LabeledContent(language.text("Weekly streak", "Հաջորդական շաբաթներ"), value: String(streak)) }
                    if result.records.isEmpty { Text(language.text("Workout recorded successfully.", "Մարզումը հաջողությամբ գրանցված է։")).font(.caption).foregroundStyle(Color.secondaryText) }
                    ForEach(Array(result.records.enumerated()), id: \.offset) { _, record in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(name(record.ex)).font(.headline)
                            Text(improvement(record))
                                .foregroundStyle(Color.brand).font(.subheadline)
                        }
                    }
                }
                if !result.roles.isEmpty {
                    Section(language.text("Muscles trained", "Մարզված մկաններ")) { MuscleMapView(values: result.roles, target: 1, language: language, counts: false) }
                }
            }
            ForEach(loggedExercises) { exercise in exerciseSection(exercise) }
            Section {
                Button(language.text("Export this workout", "Արտահանել այս մարզումը"), systemImage: "square.and.arrow.up") {
                    do {
                        document = BackupDocument(bytes: try BackupService().exportWeb(TrainingData(workouts: [workout])))
                        exporting = true
                    } catch { self.error = error.localizedDescription }
                }.accessibilityIdentifier("export-workout")
                if let error { Text(error).font(.caption).foregroundStyle(Color.secondaryText) }
            }
        }
        .navigationTitle(language.text("Workout complete", "Մարզումն ավարտված է"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button(language.text("Done", "Պատրաստ է"), action: done).accessibilityIdentifier("completion-done") } }
        .task {
            let snapshot = store.data
            do { result = try await Task.detached { try SharedTrainingDashboard().completion(data: snapshot, workout: workout) }.value }
            catch { self.error = error.localizedDescription }
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "training-workout-" + MetricService.day(workout.startedAt)) { response in
            if case .failure(let error) = response { self.error = error.localizedDescription }
        }
    }

    private var volume: Double { result?.volume ?? WorkoutLogging().volume(workout) }

    private var minutes: Int {
        let finished = workout.finishedAt ?? workout.startedAt
        return max(0, Int(finished.timeIntervalSince(workout.startedAt) / 60))
    }

    private func kilograms(_ value: Double, digits: Int) -> String {
        "\(value.formatted(.number.precision(.fractionLength(digits)))) kg"
    }

    private var loggedExercises: [WorkoutExercise] {
        workout.exercises.filter { $0.sets.contains(where: \.isLogged) }
    }

    private func exerciseSection(_ exercise: WorkoutExercise) -> some View {
        Section(exercise.definition.name(language)) {
            ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                if set.isLogged { LoggedSetRow(set: set, unit: exercise.definition.unit, language: language, index: index + 1) }
            }
        }
    }

    private func name(_ id: String) -> String {
        workout.exercises.first { $0.definition.id == id }?.definition.name(language) ?? id
    }

    private func improvement(_ record: WorkoutCompletion.Record) -> String {
        let style = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(1))
        return "\(record.prev.formatted(style)) → \(record.now.formatted(style)) kg · \(percent(record.pct))"
    }

    private func percent(_ value: Double) -> String {
        value.formatted(.number.sign(strategy: .always()).precision(.fractionLength(1))) + "%"
    }
}
