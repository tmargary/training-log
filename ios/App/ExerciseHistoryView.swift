import SwiftUI
import TrainingCore

/// The latest sessions of an exercise, with a link to all of them.
struct ExerciseHistorySection: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage
    private static let shown = 3

    var body: some View {
        let sessions = store.history(of: exercise)
        Section(language.text("Previous sessions", "Նախորդ մարզումները")) {
            if sessions.isEmpty {
                Text(language.text("Finished sets of this exercise appear here.", "Այս վարժության ավարտված մոտեցումները կհայտնվեն այստեղ։")).foregroundStyle(Color.secondaryText)
            }
            ForEach(sessions.prefix(Self.shown)) { ExerciseSessionRow(session: $0, unit: exercise.unit, language: language) }
            if !sessions.isEmpty {
                NavigationLink(language.text("All sessions (\(sessions.count))", "Բոլոր մարզումները (\(sessions.count))")) {
                    ExerciseHistoryView(store: store, exercise: exercise, language: language)
                }.accessibilityIdentifier("exercise-history")
            }
        }
    }
}

/// One value of every session as a chart: the heaviest weight, or the most repetitions, seconds or meters. Empty until there are two sessions.
struct ExerciseTrendSection: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage
    private enum Measure { case weight, amount }
    @State private var chosen: Measure?
    @State private var chosenStyle: SetStyle?

    var body: some View {
        let all = store.history(of: exercise)
        // Weights of different styles do not make one trend.
        let styles = SetStyle.allCases.filter { style in all.contains { $0.sets.contains { $0.style == style } } }
        let style = chosenStyle ?? all.first?.sets.first?.style ?? .standard
        let sessions = ExerciseHistory.sessions(all, of: style).reversed()
        let weights = points(sessions) { $0.weightKg }, amounts = points(sessions) { $0.amount }
        let hasWeights = exercise.unit.needsWeight && weights.contains { $0.value > 0 }
        let measure = hasWeights ? chosen ?? .weight : .amount
        let title = measure == .weight ? language.text("Heaviest set · kg", "Ամենածանր մոտեցումը · կգ") : language.text("Best set", "Լավագույն մոտեցումը") + " · " + exercise.unit.label(language).lowercased()
        if amounts.count > 1 || (styles.count > 1 && all.count > 1) {
            Section(title) {
                if styles.count > 1 {
                    Picker(language.text("Style", "Ձև"), selection: Binding(get: { style }, set: { chosenStyle = $0 })) {
                        ForEach(styles, id: \.self) { Text($0.name(language)).tag($0) }
                    }.accessibilityIdentifier("trend-style")
                }
                if hasWeights {
                    Picker(language.text("Chart", "Գծապատկեր"), selection: Binding(get: { measure }, set: { chosen = $0 })) {
                        Text(language.text("Weight", "Քաշ")).tag(Measure.weight)
                        Text(exercise.unit == .side ? ExerciseUnit.reps.label(language) : exercise.unit.label(language)).tag(Measure.amount)
                    }.pickerStyle(.segmented).listRowSeparator(.hidden).accessibilityIdentifier("trend-measure")
                }
                if amounts.count > 1 {
                    TrendChart(title: title, points: measure == .weight ? weights : amounts, language: language).padding(.vertical, 8)
                } else {
                    Text(language.text("The chart needs two sessions in this style.", "Գծապատկերի համար պետք է այս ձևով երկու մարզում։")).foregroundStyle(Color.secondaryText)
                }
            }
        }
    }

    private func points(_ sessions: ReversedCollection<[ExerciseHistory.Session]>, _ value: (WorkoutSet) -> Double?) -> [MetricPoint] {
        sessions.compactMap { session in session.sets.compactMap(value).max().map { MetricPoint(day: MetricService.day(session.startedAt), value: $0) } }
    }
}

/// Every exercise with finished sets, also those without a strength estimate.
struct TrainedExercisesView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var filter = ExerciseFilter()

    var body: some View {
        let counts = store.trainedExercises
        let exercises = filter.apply(to: counts.map(\.exercise), profiles: store.profiles, language: language)
        List {
            RecentExercisesSection(exercises: store.recent(among: exercises), language: language) { row($0, counts: counts).accessibilityIdentifier("recent-trained-exercise") }
            Section(language.text("All trained exercises", "Բոլոր մարզված վարժությունները")) {
                if exercises.isEmpty, !filter.query.isEmpty { ContentUnavailableView.search(text: filter.query) }
                ForEach(exercises) { row($0, counts: counts).accessibilityIdentifier("trained-exercise") }
            }
        }
        .searchable(text: $filter.query, placement: .navigationBarDrawer(displayMode: .always), prompt: language.text("Search exercises", "Որոնել վարժություններ"))
        .navigationTitle(language.text("Exercise history", "Վարժությունների պատմություն")).navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ exercise: ExerciseDefinition, counts: [(exercise: ExerciseDefinition, sessions: Int)]) -> some View {
        NavigationLink { ExerciseDetailView(store: store, exercise: exercise, language: language) } label: {
            HStack(spacing: 14) {
                ExerciseThumbnail(name: store.profile(for: exercise.id)?.frames.first, side: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name(language)).font(.subheadline.weight(.semibold))
                    Text(language.workouts(counts.first { $0.exercise == exercise }?.sessions ?? 0)).font(.caption).foregroundStyle(Color.secondaryText)
                }
            }
        }
    }
}

/// Every session of one exercise with its trend and best set.
struct ExerciseHistoryView: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage

    var body: some View {
        let sessions = store.history(of: exercise)
        List {
            ExerciseTrendSection(store: store, exercise: exercise, language: language)
            Section {
                ForEach(sessions) { session in
                    NavigationLink { WorkoutDetailView(store: store, workoutID: session.id, language: language) } label: {
                        ExerciseSessionRow(session: session, unit: exercise.unit, language: language)
                    }
                }
            }
        }
        .navigationTitle(exercise.name(language))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Date and sets of one session.
private struct ExerciseSessionRow: View {
    let session: ExerciseHistory.Session
    let unit: ExerciseUnit
    let language: TrainingLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(language.day(MetricService.day(session.startedAt))).font(.caption).foregroundStyle(Color.secondaryText)
            ForEach(Array(unit.lines(session.sets, language).enumerated()), id: \.offset) { _, line in Text(line).font(.subheadline.weight(.medium)).monospacedDigit() }
        }
        .accessibilityElement(children: .combine)
    }
}

extension WorkoutStore {
    func history(of exercise: ExerciseDefinition) -> [ExerciseHistory.Session] { ExerciseHistory(aliases: aliases).sessions(of: exercise, in: completed) }

    /// Exercises with finished sets and the number of workouts they were trained in. Older names count as the current exercise.
    var trainedExercises: [(exercise: ExerciseDefinition, sessions: Int)] {
        let history = ExerciseHistory(aliases: aliases)
        var found: [String: (exercise: ExerciseDefinition, sessions: Int)] = [:]
        for workout in completed {
            for (id, exercise) in Dictionary(workout.trainedExercises.map { (history.canonical($0.definition.id), $0.definition) }, uniquingKeysWith: { first, _ in first }) {
                found[id, default: (self.exercise(id) ?? exercise, 0)].sessions += 1
            }
        }
        return Array(found.values)
    }
}
