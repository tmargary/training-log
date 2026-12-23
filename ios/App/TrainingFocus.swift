import SwiftUI
import TrainingCore

/// The muscles some exercises train, for a title and a body map.
struct TrainingFocus {
    /// 2 for muscles that some exercise mainly trains, 1 for assisting ones.
    let roles: [String: Double]
    private let isFullBody: Bool
    private let main: [String]

    init(_ exercises: [(profile: ExerciseProfile, sets: Int)]) {
        var sets: [String: Int] = [:], roles: [String: Double] = [:], areas = Set<String>()
        for exercise in exercises {
            areas.insert(exercise.profile.area)
            for (muscle, share) in exercise.profile.roles where share > 0 {
                roles[muscle] = max(roles[muscle, default: 0], share >= 1 ? 2 : 1)
                if share >= 1 { sets[muscle, default: 0] += exercise.sets }
            }
        }
        self.roles = roles
        isFullBody = areas.isSuperset(of: ["upper", "lower"])
        // The body order breaks ties, so the title does not change between refreshes.
        main = MuscleNames.order.enumerated().filter { sets[$0.element] != nil }
            .sorted { (-(sets[$0.element] ?? 0), $0.offset) < (-(sets[$1.element] ?? 0), $1.offset) }.map(\.element)
    }

    var isEmpty: Bool { roles.isEmpty }

    func title(_ language: TrainingLanguage) -> String {
        if isFullBody || main.isEmpty { return language.text("Full body", "Ամբողջ մարմին") }
        return names(3, language)
    }

    /// The most trained muscles, when the title does not name them.
    func focus(_ language: TrainingLanguage) -> String? { isFullBody && !main.isEmpty ? names(4, language) : nil }

    private func names(_ count: Int, _ language: TrainingLanguage) -> String {
        main.prefix(count).map { MuscleNames.name($0, language) }.formatted(.list(type: .and, width: .narrow).locale(language.locale))
    }
}

extension WorkoutStore {
    /// Muscle data of an exercise, also when older records use another name for it.
    func profile(for exerciseID: String) -> ExerciseProfile? {
        profiles[exerciseID] ?? profiles[ExerciseHistory(aliases: aliases).canonical(exerciseID)]
    }

    func focus(of plan: WorkoutPlan) -> TrainingFocus {
        TrainingFocus(plan.items.compactMap { item in profile(for: item.id).map { ($0, item.sets) } })
    }

    /// Counts working sets only, like the muscle coverage.
    func focus(of workout: WorkoutSession) -> TrainingFocus {
        TrainingFocus(workout.exercises.compactMap { exercise in
            exercise.workingSets == 0 ? nil : profile(for: exercise.definition.id).map { ($0, exercise.workingSets) }
        })
    }

    /// Muscles trained, or the exercise names when none of them is classified.
    func title(of workout: WorkoutSession, _ language: TrainingLanguage) -> String {
        let focus = focus(of: workout)
        return focus.isEmpty ? workout.exerciseNames(language) : focus.title(language)
    }
}

extension WorkoutExercise {
    var workingSets: Int { sets.filter { $0.isLogged && !$0.isWarmup }.count }
}

extension WorkoutSession {
    func exerciseNames(_ language: TrainingLanguage) -> String { trainedExercises.map { $0.definition.name(language) }.joined(separator: ", ") }

    /// Sets, volume and length on one line.
    func facts(_ language: TrainingLanguage) -> String {
        let volume = WorkoutLogging().volume(self)
        return [
            language.sets(loggedSets),
            volume > 0 ? language.kilograms(volume, digits: 0) : nil,
            durationMinutes.flatMap { $0 > 0 ? language.minutes($0) : nil }
        ].compactMap { $0 }.joined(separator: " · ")
    }
}

/// Length, exercises and sets of a plan on one line.
struct PlanFacts: View {
    let plan: WorkoutPlan
    let language: TrainingLanguage

    var body: some View {
        Text([language.minutes(plan.minutes), language.exercises(plan.items.count),
              language.sets(plan.sets)].joined(separator: " · "))
            .font(.subheadline).foregroundStyle(Color.secondaryText).rollingNumber(Double(plan.minutes))
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Keeps the plan shared by the start card and the plan screen up to date.
private struct RefreshesPlan: ViewModifier {
    let model: PlanningViewModel
    let store: WorkoutStore
    @Environment(\.scenePhase) private var phase

    private struct Request: Equatable {
        let data: TrainingData
        let checkIn: WorkoutCheckIn
        let isNeeded: Bool
    }

    func body(content: Content) -> some View {
        let isNeeded = phase == .active && store.active == nil
        let usualMinutes = store.data.trainingPreferences.minutes
        content
            .onChange(of: usualMinutes, initial: true) { model.adoptUsualMinutes(usualMinutes) }
            .task(id: Request(data: store.data, checkIn: model.checkIn, isNeeded: isNeeded)) { if isNeeded { await model.refresh(data: store.data) } }
    }
}

extension View {
    /// Recalculates the plan when the training data or the check-in changes.
    func refreshesPlan(_ model: PlanningViewModel, store: WorkoutStore) -> some View { modifier(RefreshesPlan(model: model, store: store)) }
}
