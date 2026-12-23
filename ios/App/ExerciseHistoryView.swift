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

/// The best set of every session as a chart. Empty until there are two sessions.
struct ExerciseTrendSection: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage

    var body: some View {
        let points = store.history(of: exercise).reversed().compactMap { session in
            session.topSet.flatMap { exercise.unit.needsWeight ? $0.weightKg : $0.amount }.map { MetricPoint(day: MetricService.day(session.startedAt), value: $0) }
        }
        if points.count > 1 {
            let title = exercise.unit.needsWeight ? language.text("Heaviest set · kg", "Ամենածանր մոտեցումը · կգ") : language.text("Best set", "Լավագույն մոտեցումը")
            Section(title) { TrendChart(title: title, points: points, language: language).padding(.vertical, 8) }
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
}
