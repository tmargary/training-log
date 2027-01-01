import Foundation
import TrainingCore

/// Values typed for a set that is not logged yet.
struct SetDraft: Codable, Equatable {
    var weight: String?
    /// Repetitions, meters or seconds. Time typed in minutes is kept in seconds.
    var amount: String?
    /// What the cardio machine is set to.
    var level: String?
    var rir: Int?
    var style: SetStyle?

    /// The number in a field. An empty one stands for the value shown in grey, and unreadable text for none.
    static func value(_ text: String?, otherwise suggested: Double?) -> Double? {
        guard let text, !text.trimmingCharacters(in: .whitespaces).isEmpty else { return suggested }
        return Double(userInput: text)
    }
}

/// The next set to perform, with the values that logging it would store.
struct NextSet: Equatable {
    let exercise: WorkoutExercise
    let set: WorkoutSet
    let number: Int
    let weight: Double?
    let amount: Double?
    let rir: Int?
    let style: SetStyle
    let measure: SetMeasure
    /// Zero stands for none. Nil when it was typed and cannot be read.
    let level: Double?

    var canLog: Bool { measure.accepts(weight: weight, amount: amount, level: level) }

    func load(_ language: TrainingLanguage) -> String? {
        measure.load(weight: weight, amount: amount, level: level == 0 ? nil : level, language)
    }

    func detail(_ language: TrainingLanguage) -> String {
        let position = language.text("Set \(number) of \(exercise.sets.count)", "Մոտեցում \(number)/\(exercise.sets.count)")
        return [position, style.label(language), load(language)].compactMap { $0 }.joined(separator: " · ")
    }
}

/// Settings for the time during a workout.
enum WorkoutPreference {
    static let keepsScreenOn = "training.workout.keepsScreenOn"
    static let showsLiveActivity = "training.workout.liveActivity"
    static let playsSound = "training.workout.alertSound"
    static func isOn(_ key: String, in defaults: UserDefaults = .standard) -> Bool { defaults.object(forKey: key) as? Bool ?? true }
}

/// The current workout for every place that can act on it: the app, the Live Activity, notifications and Siri.
///
/// It lives as long as the process because the system can run an action without showing any screen.
@MainActor
@Observable
final class WorkoutSessionModel {
    static let shared = WorkoutSessionModel()

    enum ActionError: BilingualError {
        case noWorkout, nothingToLog, needsValues
        func message(_ language: TrainingLanguage) -> String {
            switch self {
            case .noWorkout: language.text("Start a workout first.", "Նախ սկսիր մարզում։")
            case .nothingToLog: language.text("All sets are already logged.", "Բոլոր մոտեցումներն արդեն գրանցված են։")
            case .needsValues: language.text("Open the app to enter the weight and reps for this set.", "Բացիր հավելվածը՝ այս մոտեցման քաշն ու կրկնությունները մուտքագրելու համար։")
            }
        }
    }

    private(set) var store: WorkoutStore?
    private(set) var startupError: String?
    let timer: RestTimerController
    /// What something outside the app asked for. The root view shows it and clears it.
    enum Request { case show, startOrResume }
    var request: Request?
    /// The exercise whose sets the workout page shows.
    var openExercise: UUID?
    /// Not observed, so typing does not redraw the whole workout.
    @ObservationIgnored private var drafts: [UUID: SetDraft] {
        didSet {
            defaults.set(try? JSONEncoder().encode(drafts), forKey: Self.draftsKey)
            let weights = Self.weights(in: drafts)
            if weights != typedWeights { typedWeights = weights }
        }
    }
    /// The weights among the drafts. Observed, because the waiting sets after a typed weight follow it.
    private var typedWeights: [UUID: Double] = [:]
    private static func weights(in drafts: [UUID: SetDraft]) -> [UUID: Double] { drafts.compactMapValues { SetDraft.value($0.weight, otherwise: nil) } }
    private static let draftsKey = "training.workout.drafts"
    private let defaults: UserDefaults
    @ObservationIgnored private var lastLog: Date?
    private let logging = WorkoutLogging()
    let activity: LiveActivityController

    init(store: WorkoutStore? = nil, timer: RestTimerController = RestTimerController(), defaults: UserDefaults = .standard,
         activity: LiveActivityController = LiveActivityController()) {
        self.defaults = defaults
        self.activity = activity
        drafts = defaults.data(forKey: Self.draftsKey).flatMap { try? JSONDecoder().decode([UUID: SetDraft].self, from: $0) } ?? [:]
        self.store = store
        self.timer = timer
        typedWeights = Self.weights(in: drafts)
        timer.nextSet = { [weak self] in
            guard let next = self?.nextSet else { return nil }
            let language = TrainingLanguage.current
            return RestTimerController.NextSetNotice(id: next.set.id, text: "\(next.exercise.definition.name(language)) · \(next.detail(language))", canLog: next.canLog)
        }
        // A finished hold is logged with the time held, and the rest begins.
        timer.holdFinished = { [weak self] setID, seconds in
            guard let self, let exercise = self.store?.active?.exercises.first(where: { $0.sets.contains { $0.id == setID } }) else { return }
            let level = exercise.sets.firstIndex { $0.id == setID }.flatMap { self.planned($0, of: exercise)?.level }
            self.log(setID, in: exercise.id, weight: nil, amount: Double(seconds), rir: nil, level: level)
        }
    }

    func open() {
        guard store == nil else { return }
        do {
            let opened = try WorkoutStore(repository: LocalWorkoutRepository(armenianNames: WorkoutStore.libraryNames()), catalog: WorkoutStore.bundledCatalog())
            #if DEBUG
            try UITestSupport.seed(opened)
            #endif
            store = opened
            startupError = nil
        } catch { startupError = error.userMessage }
    }

    // MARK: Sets

    var nextSet: NextSet? {
        guard let store, let session = store.active, let position = logging.next(in: session),
              let exercise = session.exercises.first(where: { $0.id == position.exerciseID }),
              let index = exercise.sets.firstIndex(where: { $0.id == position.setID }) else { return nil }
        return planned(index, of: exercise, in: session, store: store)
    }

    /// The values that logging this set now would store: typed ones first, then the suggestion.
    func planned(_ index: Int, of exercise: WorkoutExercise) -> NextSet? {
        guard let store, let session = store.active, exercise.sets.indices.contains(index) else { return nil }
        return planned(index, of: exercise, in: session, store: store)
    }

    private func planned(_ index: Int, of exercise: WorkoutExercise, in session: WorkoutSession, store: WorkoutStore) -> NextSet {
        let draft = drafts[exercise.sets[index].id]
        let earlier = logging.earlierSessions(of: exercise, in: session, history: store.completed, aliases: store.aliases)
        let style = draft?.style ?? logging.style(for: exercise, index: index, previous: earlier.first?.sets ?? [])
        let entry = suggestion(index, of: exercise, style: style, earlier: earlier, store: store).entry
        let measure = store.measure(of: exercise.definition)
        return NextSet(exercise: exercise, set: exercise.sets[index], number: index + 1,
                       weight: exercise.definition.unit.needsWeight ? SetDraft.value(draft?.weight, otherwise: entry.weight ?? 0) : nil,
                       amount: SetDraft.value(draft?.amount, otherwise: entry.amount), rir: draft?.rir ?? exercise.sets[index].rir, style: style, measure: measure,
                       level: measure.level == nil ? entry.level ?? 0 : SetDraft.value(draft?.level, otherwise: entry.level ?? 0))
    }

    /// What a set of this style begins with, and the same set of the last session in that style.
    func suggestion(_ index: Int, of exercise: WorkoutExercise, style: SetStyle) -> (entry: WorkoutLogging.Entry, previous: WorkoutSet?) {
        guard let store, let session = store.active else { return (WorkoutLogging.Entry(weight: nil, amount: nil), nil) }
        let earlier = logging.earlierSessions(of: exercise, in: session, history: store.completed, aliases: store.aliases)
        return suggestion(index, of: exercise, style: style, earlier: earlier, store: store)
    }

    private func suggestion(_ index: Int, of exercise: WorkoutExercise, style: SetStyle, earlier: [ExerciseHistory.Session], store: WorkoutStore) -> (entry: WorkoutLogging.Entry, previous: WorkoutSet?) {
        let id = exercise.definition.id, previous = ExerciseHistory.sessions(earlier, of: style).first?.sets ?? []
        let typed = exercise.sets.indices.prefix(index).reduce(into: [UUID: Double]()) { result, position in
            let id = exercise.sets[position].id
            guard let weight = typedWeights[id] else { return }
            if (drafts[id]?.style ?? logging.style(for: exercise, index: position, previous: earlier.first?.sets ?? [])) == style { result[id] = weight }
        }
        let entry = logging.entry(for: exercise, index: index, previous: previous, typed: typed, style: style,
                                  bodyweight: store.profiles[id]?.bodyweight ?? false, increment: store.weightStep(for: id))
        let position = exercise.sets[..<index].filter { !$0.isDrop && !$0.isWarmup && (!$0.isLogged || $0.style == style) }.count
        return (entry, exercise.sets[index].isDrop || !previous.indices.contains(position) ? nil : previous[position])
    }

    /// Remembers typed values, so logging from the Lock Screen stores what the app shows.
    func draft(for setID: UUID) -> SetDraft? { drafts[setID] }
    /// They are stored, so they also survive closing the app.
    func keepDraft(_ draft: SetDraft, for setID: UUID) {
        let current = Set(store?.active?.exercises.flatMap(\.sets).filter { !$0.isLogged }.map(\.id) ?? [])
        var kept = drafts.filter { current.contains($0.key) }
        // A changed weight also counts for the sets after this one, whatever was typed there before.
        if let weight = SetDraft.value(draft.weight, otherwise: nil), weight != SetDraft.value(kept[setID]?.weight, otherwise: nil),
           let sets = store?.active?.exercises.first(where: { $0.sets.contains { $0.id == setID } })?.sets, let index = sets.firstIndex(where: { $0.id == setID }) {
            for later in sets[(index + 1)...] { kept[later.id]?.weight = nil }
        }
        kept[setID] = draft
        drafts = kept
    }

    @discardableResult
    func log(_ setID: UUID, in exerciseID: UUID, weight: Double?, amount: Double, rir: Int?, style: SetStyle = .standard, level: Double? = nil) -> Bool {
        guard let store, store.change({ try $0.logSet(exerciseID: exerciseID, setID: setID, weightKg: weight, amount: amount, rir: rir, style: style, level: level) }) else { return false }
        drafts[setID] = nil
        lastLog = Date()
        startRest(after: setID)
        return true
    }

    /// Whether a tap on a log button comes right after a set was logged. It was meant for that set, not for the one that took its place.
    func isRepeatedTap(at now: Date = Date()) -> Bool { lastLog.map { (0..<0.7).contains(now.timeIntervalSince($0)) } ?? false }

    /// Opens a logged set again with its values. The rest that it started ends.
    @discardableResult
    func undo(_ set: WorkoutSet, in exerciseID: UUID) -> Bool {
        guard let store, let session = store.active else { return false }
        let latest = session.exercises.flatMap(\.sets).compactMap(\.loggedAt).max()
        guard store.change({ try $0.undoSet(exerciseID: exerciseID, setID: set.id) }) else { return false }
        keepDraft(SetDraft(rir: set.rir, style: set.style), for: set.id)
        lastLog = nil
        if set.loggedAt == latest, timer.holdSetID == nil { timer.cancel() }
        return true
    }

    /// The waiting sets of the superset round that begins with this set, when there is more than one.
    func openRound(from setID: UUID) -> [NextSet] {
        guard let store, let session = store.active else { return [] }
        let round = logging.openRound(from: setID, in: session).compactMap { position -> NextSet? in
            guard let exercise = session.exercises.first(where: { $0.id == position.exerciseID }),
                  let index = exercise.sets.firstIndex(where: { $0.id == position.setID }) else { return nil }
            return planned(index, of: exercise, in: session, store: store)
        }
        return round.count > 1 ? round : []
    }

    /// Logs a whole round with the shown values in one step, then rests. A set without values stays open.
    func logRound(from setID: UUID) {
        let round = openRound(from: setID).filter(\.canLog), now = Date()
        guard let store, let last = round.last, store.change({ session in
            for (order, next) in round.enumerated() {
                try session.logSet(exerciseID: next.exercise.id, setID: next.set.id, weightKg: next.weight, amount: next.amount ?? 0, rir: next.rir, style: next.style, level: next.level,
                                   at: now.addingTimeInterval(Double(order) / 1000))
            }
        }) else { return }
        for next in round { drafts[next.set.id] = nil }
        lastLog = now
        startRest(after: last.set.id)
    }

    /// Whether the last workout reached the top of the range without RIR, and the next weight is too big a step to take without it.
    /// The limit is that of `suggestCoachedLoad` in the shared rules.
    func lacksRIR(_ exercise: WorkoutExercise) -> Bool {
        guard let store, let plan = exercise.prescription, plan.reason == "steady", let load = plan.load, let last = store.history(of: exercise.definition).first else { return false }
        let sets = last.sets.filter { $0.weightKg == load }
        return store.weightStep(for: exercise.definition.id) > load * 0.1 && sets.count >= plan.sets && sets.last?.rir == nil && sets.allSatisfy { ($0.amount ?? 0) >= plan.high }
    }

    /// The estimated maximum of an exercise when its sets today beat every earlier workout.
    func record(of exercise: WorkoutExercise) -> LiveRecord? {
        guard let store, store.profile(for: exercise.definition.id)?.noEstimate != true, exercise.sets.contains(where: \.isLogged) else { return nil }
        return logging.record(of: exercise, earlier: store.history(of: exercise.definition))
    }

    /// Logs the next set with the shown values. With `expected`, does nothing when that set was already logged.
    @discardableResult
    func logNextSet(expected: UUID? = nil) throws -> NextSet? {
        open()
        guard let store, store.active != nil else { throw ActionError.noWorkout }
        guard let next = nextSet else { throw ActionError.nothingToLog }
        if let expected, expected != next.set.id { return nil }
        guard next.canLog, let amount = next.amount else { throw ActionError.needsValues }
        guard log(next.set.id, in: next.exercise.id, weight: next.weight, amount: amount, rir: next.rir, style: next.style, level: next.level) else {
            defer { store.errorMessage = nil }
            throw DataError.invalid(store.errorMessage ?? "")
        }
        return next
    }

    func startRest(after setID: UUID) {
        guard let session = store?.active else { return }
        timer.attach(to: session)
        if let seconds = logging.rest(after: setID, in: session) { timer.startRest(seconds: seconds) } else { timer.cancel() }
    }

    func startRest(seconds: Int) throws {
        open()
        guard let session = store?.active else { throw ActionError.noWorkout }
        timer.attach(to: session)
        timer.startRest(seconds: seconds)
    }

    // MARK: Live Activity

    var snapshot: LiveActivityController.Snapshot? {
        guard let session = store?.active, !session.isStale() else { return nil }
        let language = TrainingLanguage.current
        let next = nextSet
        return LiveActivityController.Snapshot(workoutID: session.id, startedAt: session.startedAt, state: .init(
            exercise: next?.exercise.definition.name(language), detail: next?.detail(language),
            setID: next.flatMap { $0.canLog ? $0.set.id.uuidString : nil },
            loggedSets: session.loggedSets, totalSets: session.totalSets,
            restStart: timer.deadline?.addingTimeInterval(-timer.duration), restEnd: timer.deadline,
            isHold: timer.holdSetID != nil, language: language.rawValue))
    }

    /// Brings the Live Activity and the pending alert up to date.
    func syncActivity() async {
        guard store != nil else { return }
        await timer.finishScheduling()
        await activity.show(WorkoutPreference.isOn(WorkoutPreference.showsLiveActivity, in: defaults) ? snapshot : nil)
    }
}

extension WorkoutSessionModel: WorkoutIntentHandling {
    func logSet(id: String) async throws {
        open()
        try logNextSet(expected: UUID(uuidString: id))
        await syncActivity()
    }
    func extendRest() async { open(); timer.extend(); await syncActivity() }
    func skipRest() async { open(); timer.cancel(); await syncActivity() }
}

extension SetMeasure {
    /// Whether these values can be stored for one set.
    func accepts(weight: Double?, amount: Double?, level: Double?) -> Bool {
        guard let amount, amount > 0, amount <= 86400, !unit.wholeNumber || amount.rounded() == amount else { return false }
        guard let level, CardioLevel.range.contains(level) else { return false }
        return !unit.needsWeight || weight.map { (0...10000).contains($0) } ?? false
    }
}
