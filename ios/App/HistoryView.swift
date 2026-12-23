import SwiftUI
import TrainingCore

/// Training days on a calendar, the chosen day in detail, and every workout by month.
@MainActor
struct HistoryView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var query = ""
    /// Nil until the user picks one: the latest training day and its month are shown.
    @State private var pickedDay: Date?
    @State private var pickedMonth: Date?
    @State private var destination: TrainingDestination?

    var body: some View {
        let history = WorkoutHistory()
        let months = history.months(store.completed, matching: query)
        List {
            if query.isEmpty { overview(history.days(store.completed)) }
            ForEach(months) { month in
                Section {
                    ForEach(month.workouts) { workout in
                        link(workout) { HistoryRow(store: store, workout: workout, language: language) }
                    }
                } header: {
                    Text(month.id, format: .dateTime.month(.wide).year())
                }
            }
        }
        .motion(Motion.enter, value: months)
        .motion(Motion.enter, value: pickedDay)
        .searchable(text: $query, prompt: language.text("Search exercises and notes", "Որոնել վարժություններ և նշումներ"))
        .overlay {
            if !store.completed.isEmpty && months.isEmpty { ContentUnavailableView.search(text: query) }
            if store.completed.isEmpty {
                ContentUnavailableView(language.text("No workouts yet", "Դեռ մարզումներ չկան"), systemImage: "calendar", description: Text(language.text("Finished workouts appear here.", "Ավարտված մարզումները կհայտնվեն այստեղ։")))
            }
        }
        .opensTraining($destination, store: store, language: language)
        .navigationTitle(language.text("History", "Պատմություն")).compactLargeTitle()
    }

    @ViewBuilder
    private func overview(_ days: [Date: [WorkoutSession]]) -> some View {
        // Deleting the only workout of the picked day falls back to the latest one.
        if let day = pickedDay.flatMap({ days[$0] == nil ? nil : $0 }) ?? days.keys.max(), let workouts = days[day] {
            Section {
                HistoryCalendar(days: days, language: language, month: Binding(get: { pickedMonth ?? day }, set: { pickedMonth = $0 }),
                                selected: Binding(get: { day }, set: { pickedDay = $0 }))
            }
            Section {
                ForEach(workouts) { workout in
                    link(workout) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(store.title(of: workout, language)).font(.title3.bold())
                            Text(workout.facts(language)).font(.subheadline).foregroundStyle(Color.secondaryText)
                        }.accessibilityElement(children: .combine)
                    }.listRowSeparator(.hidden, edges: .bottom)
                    WorkoutOverview(store: store, workout: workout, language: language, destination: $destination)
                        .padding(.bottom, 6).id(workout.id)
                }
            } header: {
                Text(day, format: .dateTime.weekday(.wide).day().month(.wide))
            }
        }
    }

    private func link(_ workout: WorkoutSession, @ViewBuilder label: () -> some View) -> some View {
        NavigationLink { WorkoutDetailView(store: store, workoutID: workout.id, language: language) } label: { label() }
            .accessibilityIdentifier("history-session")
            .workoutRowActions(workout, store: store, language: language)
    }
}

/// The body map of a workout, with every exercise or those of the chosen muscle.
private struct WorkoutOverview: View {
    let store: WorkoutStore
    let workout: WorkoutSession
    let language: TrainingLanguage
    @Binding var destination: TrainingDestination?

    var body: some View {
        let focus = store.focus(of: workout)
        if focus.isEmpty { exercises } else {
            MuscleExplorer(store: store, values: focus.roles, workouts: [workout], style: .roles, language: language, destination: $destination, height: 210) { exercises }
        }
    }

    private var exercises: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(workout.trainedExercises) { exercise in
                HStack(alignment: .top, spacing: 12) {
                    ExerciseThumbnail(name: store.profile(for: exercise.definition.id)?.frames.first, side: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(exercise.definition.name(language)).font(.subheadline.weight(.semibold))
                        ForEach(Array(exercise.definition.unit.lines(exercise.sets.filter(\.isLogged), language).enumerated()), id: \.offset) { _, line in
                            Text(line).font(.subheadline).monospacedDigit().foregroundStyle(Color.secondaryText)
                        }
                    }
                }.accessibilityElement(children: .combine)
            }
        }
    }
}

private struct HistoryRow: View {
    let store: WorkoutStore
    let workout: WorkoutSession
    let language: TrainingLanguage

    var body: some View {
        let focus = store.focus(of: workout)
        HStack(alignment: .center, spacing: 14) {
            VStack(spacing: 0) {
                Text(workout.startedAt, format: .dateTime.weekday(.abbreviated)).font(.caption2)
                Text(workout.startedAt, format: .dateTime.day()).font(.title3.bold()).monospacedDigit()
            }
            .foregroundStyle(Color.brand)
            .frame(minWidth: 48, minHeight: 48)
            .background(.mint.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(store.title(of: workout, language)).font(.subheadline.weight(.semibold)).lineLimit(2)
                if !focus.isEmpty { Text(workout.exerciseNames(language)).font(.caption).lineLimit(2) }
                Text(workout.facts(language)).font(.caption).foregroundStyle(Color.secondaryText)
            }.frame(maxWidth: .infinity, alignment: .leading)
            if !focus.isEmpty { MuscleFigures(values: focus.roles, target: 2, language: language, isLabelled: false).frame(width: 66) }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}
