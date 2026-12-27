import Foundation
import TrainingCore

/// Fills coming days with the chosen creator: one day on its page, or all that the week still needs.
@MainActor
@Observable
final class PlanAheadBuilder {
    var creator = WorkoutCreator.algorithm { didSet { if creator != oldValue { forgetAnswer(); error = nil } } }
    private(set) var state = AIBuildState()
    /// Which day of the week Apple's model is working on.
    private(set) var progress: (day: Int, count: Int)?
    private(set) var error: String?
    /// Days as they were pasted. While the user leaves them so, a newer answer takes their place.
    private var pasted: [String: PlannedDay] = [:]

    /// A reason or a problem belongs to the choices it was given for.
    func forgetAnswer() { state = AIBuildState(isAsking: state.isAsking) }

    // MARK: Algorithm and Apple's model

    func fillWeek(in store: WorkoutStore) async {
        guard begin() else { return }
        defer { end() }
        do {
            if creator == .apple {
                let open = WeekPlanner().openDays(store.data)
                // One after another: each day is chosen for what the days before it will have trained.
                for (index, day) in open.enumerated() {
                    progress = (index + 1, open.count)
                    _ = try await ask(for: day, in: store)
                }
            } else {
                let data = store.data, exercises = store.definitions
                let filled = try await inBackground { try WeekPlanner().fillWeek(data, exercises: exercises) }
                let added = filled.plannedDays.filter { data.plannedDay(on: $0.day) == nil }
                store.updateData { data in for day in added where data.plannedDay(on: day.day) == nil { try data.setPlannedDay(day) } }
            }
        } catch { fail(error) }
    }

    /// Asks Apple's model for one day.
    func build(_ planned: PlannedDay, in store: WorkoutStore) async {
        guard begin() else { return }
        defer { end() }
        do { state.reason = try await ask(for: planned, in: store) } catch { fail(error) }
    }

    /// Returns why the model chose the exercises it did, or nil when the day was changed meanwhile.
    private func ask(for planned: PlannedDay, in store: WorkoutStore) async throws -> String? {
        let exercises = store.definitions, rules = store.data.coachingRules, data = store.data
        let request = try await inBackground { try WeekPlanner().request(for: planned, data: data, exercises: exercises) }
        let answer = try await AIWorkoutModel.choose(request.prompt, rules: rules, isStretching: planned.isStretching)
        let found = request.exercises(picks: answer.picks)
        return try await store.fill(planned) { _ in found } ? answer.reason : nil
    }

    private func begin() -> Bool {
        guard !state.isAsking else { return false }
        state = AIBuildState(isAsking: true)
        error = nil
        return true
    }

    private func end() { state.isAsking = false; progress = nil }

    private func fail(_ error: any Error) {
        if creator == .apple { state.fail(error) } else { self.error = error.userMessage }
    }

    // MARK: Another AI

    /// Takes the workouts of an answer. Days that the user planned stay.
    func receiveWeek(_ text: String, in store: WorkoutStore) {
        let today = MetricService.day(Date()), data = store.data, open = WeekPlanner().openDays(data)
        var unknown: [String] = []
        let found = (SessionExchange.parseDays(text) ?? [:]).filter { $0.key >= today }.compactMap { day, session -> PlannedDay? in
            let current = data.plannedDay(on: day)
            guard current == nil || current == pasted[day] else { return nil }
            let asked = current ?? open.first { $0.day == day }
            return store.planned(session, on: day, asked: asked, unknown: &unknown)
        }
        take(found, unknown: unknown, in: store)
    }

    /// Takes the workout for one day, whether the answer names the day or not.
    func receive(_ text: String, for planned: PlannedDay, in store: WorkoutStore) {
        var unknown: [String] = []
        let session = SessionExchange.parseDays(text).flatMap { $0[planned.day] } ?? SessionExchange.parse(text)
        let found = session.flatMap { store.planned($0, on: planned.day, asked: planned, unknown: &unknown) }
        take(found.map { [$0] } ?? [], unknown: unknown, in: store)
    }

    private func take(_ days: [PlannedDay], unknown: [String], in store: WorkoutStore) {
        state = AIBuildState(importFailed: days.isEmpty, unknown: Array(Set(unknown)).sorted())
        guard !days.isEmpty, store.updateData({ data in for day in days { try data.setPlannedDay(day) } }) else { return }
        for day in days { pasted[day.day] = day }
    }
}

extension WorkoutStore {
    /// Another AI's session as a planned day. Nil when none of its exercises is known.
    func planned(_ session: SessionExchange.Session, on day: String, asked: PlannedDay?, unknown: inout [String]) -> PlannedDay? {
        let made = SessionExchange.plan(session, catalog: exchangeCatalog)
        unknown += made.unknown
        guard !made.plan.items.isEmpty else { return nil }
        let exercises = made.plan.items.map(PlannedDay.Exercise.init(imported:))
        let isStretching = Stretching.isStretching(exercises.map(\.id))
        return PlannedDay(day: day, groups: asked?.groups ?? half(trainedBy: exercises), minutes: asked?.minutes ?? (isStretching ? Stretching.usualMinutes : data.trainingPreferences.minutes),
                          isStretching: asked?.isStretching ?? isStretching, exercises: exercises)
    }

    /// The half of the body that all exercises mainly train, or none for the whole body.
    private func half(trainedBy exercises: [PlannedDay.Exercise]) -> [TrainingPreferences.Priority] {
        let trained = Set(exercises.flatMap { profile(for: $0.id)?.primaryMuscles(order: MuscleNames.order) ?? [] })
        guard !trained.isEmpty else { return [] }
        return [TrainingPreferences.Priority.upperBody, TrainingPreferences.Priority.lowerBody].first { trained.isSubset(of: $0.flatMap(\.muscles)) } ?? []
    }
}
