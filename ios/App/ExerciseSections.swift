import SwiftUI
import TrainingCore

/// The exercises of the last three months, above the entire library wherever an exercise is searched. The latest one comes first.
struct RecentExercisesSection<Row: View>: View {
    let exercises: [ExerciseDefinition]
    let language: TrainingLanguage
    @ViewBuilder let row: (ExerciseDefinition) -> Row
    @State private var showsAll = false
    /// More would push the library too far down.
    private static var limit: Int { 6 }

    var body: some View {
        if !exercises.isEmpty {
            Section(language.text("Used in the last 3 months", "Օգտագործված վերջին 3 ամսում")) {
                ForEach(showsAll ? exercises : Array(exercises.prefix(Self.limit)), content: row)
                if !showsAll, exercises.count > Self.limit {
                    Button(language.text("Show all \(exercises.count)", "Ցուցադրել բոլորը՝ \(exercises.count)")) { showsAll = true }
                        .accessibilityIdentifier("show-all-recent")
                }
            }
        }
    }
}

extension ExerciseFilter {
    /// Heading of the list below the recent exercises.
    func libraryTitle(_ language: TrainingLanguage) -> String {
        ([language.text("Entire library", "Ամբողջ գրադարանը")] + (muscles.isEmpty ? [] : [muscles.map { MuscleNames.name($0, language) }.joined(separator: ", ")])).joined(separator: " · ")
    }
}

extension WorkoutStore {
    /// Five exercises for this moment of the workout, from the app's own, the user's and the ones trained before.
    func nextSuggestions(for session: WorkoutSession) -> (stage: NextExerciseSuggester.Stage, list: [NextExerciseSuggester.Suggestion]) {
        let suggester = NextExerciseSuggester(profiles: profiles, aliases: aliases)
        return (suggester.stage(of: session, in: data), suggester.suggestions(from: catalog, session: session, data: data))
    }

    /// The exercises among these that were trained in the last three months, latest first.
    func recent(among exercises: [ExerciseDefinition], now: Date = Date()) -> [ExerciseDefinition] {
        let listed = Dictionary(exercises.map { ($0.id, $0) }) { first, _ in first }
        return ExerciseHistory(aliases: aliases).recentExercises(in: completed, now: now).compactMap { listed[$0] }
    }
}
