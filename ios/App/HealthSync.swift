import HealthKit
import SwiftUI
import TrainingCore
import os

/// Keeps Apple Health and the app in step, once the user turns it on: finished workouts go to Health, and body weight,
/// sleep and heart rate come from it. A watch reaches the app this way.
enum HealthSync {
    /// When the user turned syncing on, as seconds since 1970. Zero while it is off.
    static let sinceKey = "health.since"
    /// What the last look into Health brought, for Settings: when it was, how many days with a weight and with sleep it showed, and what went wrong.
    static let checkedKey = "health.checked", seenWeightsKey = "health.seenWeights", seenNightsKey = "health.seenNights", errorKey = "health.error"
    /// Why finished workouts did not reach Health the last time.
    static let sendErrorKey = "health.sendError"
    private static let sentKey = "health.sentWorkouts", takenKey = "health.takenWeights"
    private static let takenNightsKey = "health.takenNights", filledKey = "health.sleptWorkouts"
    private static let store = HKHealthStore()
    private static let logger = Logger(subsystem: "com.tigran.traininglog", category: "Health")

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }
    private static var since: Date? {
        let seconds = UserDefaults.standard.double(forKey: sinceKey)
        return seconds > 0 ? Date(timeIntervalSince1970: seconds) : nil
    }
    private static let weight = HKQuantityType(.bodyMass), heart = HKQuantityType(.heartRate), sleep = HKCategoryType(.sleepAnalysis)

    static func requestAccess() async throws {
        try await store.requestAuthorization(toShare: [HKObjectType.workoutType()], read: [heart, weight, sleep])
    }

    /// Average and highest heart rate between two moments, if anything recorded it.
    static func heartRate(from start: Date, to end: Date) async -> (average: Int, highest: Int)? {
        guard isAvailable, since != nil else { return nil }
        let query = HKStatisticsQueryDescriptor(predicate: .quantitySample(type: heart, predicate: HKQuery.predicateForSamples(withStart: start, end: end)),
                                                options: [.discreteAverage, .discreteMax])
        let perMinute = HKUnit.count().unitDivided(by: .minute())
        guard let result = try? await query.result(for: store),
              let average = result.averageQuantity()?.doubleValue(for: perMinute),
              let highest = result.maximumQuantity()?.doubleValue(for: perMinute) else { return nil }
        return (Int(average.rounded()), Int(highest.rounded()))
    }

    /// What Health has that the app should store: weights and nights of sleep, by day.
    struct Incoming { var weights: [String: Double] = [:], nights: [String: Double] = [:] }

    /// Sends the workouts Health lacks.
    static func send(_ data: TrainingData) async {
        guard isAvailable, let since else { return }
        await sendWorkouts(data, since: since)
    }

    /// Brings in what Health has now, and again whenever something is added there, until the task ends.
    @MainActor
    static func follow(into store: WorkoutStore) async {
        guard isAvailable, since != nil else { return }
        // Asks only about a kind of data added since syncing was turned on.
        do { try await requestAccess() } catch { return failed(error) }
        await receive(into: store)
        for await _ in additions() { await receive(into: store) }
    }

    /// Reads once and stores what is new.
    @MainActor
    static func receive(into store: WorkoutStore) async {
        guard isAvailable, since != nil else { return }
        do {
            let start = Date().addingTimeInterval(-90 * 86_400)
            let samples = try await weights(from: start), nights = HealthExchange.nights(try await asleep(from: start))
            guard !Task.isCancelled else { return }
            let incoming = Incoming(weights: HealthExchange.newWeights(samples, in: store.data, taken: taken(takenKey)),
                                    nights: HealthExchange.newNights(nights, in: store.data, taken: taken(takenNightsKey)))
            keep(incoming, in: store)
            let defaults = UserDefaults.standard
            defaults.set(Date().timeIntervalSince1970, forKey: checkedKey)
            defaults.set(Set(samples.map { MetricService.day($0.date) }).count, forKey: seenWeightsKey)
            defaults.set(nights.count, forKey: seenNightsKey)
            defaults.removeObject(forKey: errorKey)
        } catch { failed(error) }
    }

    /// Takes everything in Health as new again, for a fresh start of syncing.
    static func forgetTaken() {
        for key in [takenKey, takenNightsKey] { UserDefaults.standard.removeObject(forKey: key) }
    }

    private static func failed(_ error: any Error) {
        guard !Task.isCancelled, !(error is CancellationError) else { return }
        logger.error("Health was not read: \(error.localizedDescription, privacy: .public)")
        UserDefaults.standard.set(error.localizedDescription, forKey: errorKey)
    }

    /// A signal each time a weight or a night of sleep is added to Health or removed.
    private static func additions() -> AsyncStream<Void> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let task = Task {
                let recent = HKQuery.predicateForSamples(withStart: Date().addingTimeInterval(-3 * 86_400), end: nil)
                let query = HKAnchoredObjectQueryDescriptor(predicates: [.sample(type: weight, predicate: recent), .sample(type: sleep, predicate: recent)], anchor: nil)
                do { for try await _ in query.results(for: store) { continuation.yield() } }
                catch { logger.error("Health is not followed: \(error.localizedDescription, privacy: .public)") }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Stores what came in. The workout under way also gets last night's sleep, once, if none was typed in.
    @MainActor
    static func keep(_ incoming: Incoming, in store: WorkoutStore) {
        let filled = Set(UserDefaults.standard.stringArray(forKey: filledKey) ?? [])
        let waiting = store.data.workouts.first { $0.status == .active && $0.sleepHours == nil && !filled.contains($0.id.uuidString) }
        let slept = waiting.flatMap { workout -> (id: UUID, hours: Double)? in
            let day = MetricService.day(workout.startedAt)
            let hours = incoming.nights[day] ?? store.data.records(MetricKind.sleep.rawValue)[day]?["hours"].number
            return hours.map { (workout.id, $0) }
        }
        guard !incoming.weights.isEmpty || !incoming.nights.isEmpty || slept != nil else { return }
        let stored = store.updateData { data in
            for (day, kg) in incoming.weights {
                data.setRecord(.object(["date": .string(day), "kg": .numeric(kg), "src": .string("health")]),
                               id: day, collection: MetricKind.weights.rawValue)
            }
            for (day, hours) in incoming.nights {
                data.setRecord(.object(["date": .string(day), "hours": .numeric(hours), "src": .string("health")]),
                               id: day, collection: MetricKind.sleep.rawValue)
            }
            if let slept, let index = data.workouts.firstIndex(where: { $0.id == slept.id }) {
                try data.workouts[index].updateVitals(bodyWeightKg: data.workouts[index].bodyWeightKg, sleepHours: slept.hours)
            }
        }
        guard stored else { return }
        took(incoming.weights.keys, key: takenKey)
        took(incoming.nights.keys, key: takenNightsKey)
        if let slept { took([slept.id.uuidString], key: filledKey) }
    }

    private static func taken(_ key: String) -> Set<String> { Set(UserDefaults.standard.stringArray(forKey: key) ?? []) }

    private static func took(_ values: some Sequence<String>, key: String) {
        let defaults = UserDefaults.standard
        defaults.set(taken(key).union(values).sorted(), forKey: key)
    }

    private static func sendWorkouts(_ data: TrainingData, since: Date) async {
        var sent = UserDefaults.standard.dictionary(forKey: sentKey) as? [String: Int] ?? [:]
        let changes = HealthExchange.changes(in: data, since: since, sent: sent)
        do {
            for session in changes.save {
                let configuration = HKWorkoutConfiguration()
                configuration.activityType = session.isStretching ? .flexibility : .traditionalStrengthTraining
                configuration.locationType = .indoor
                let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: .local())
                try await builder.beginCollection(at: session.start)
                try await builder.addMetadata([HKMetadataKeySyncIdentifier: session.id.uuidString, HKMetadataKeySyncVersion: session.version])
                try await builder.endCollection(at: session.end)
                _ = try await builder.finishWorkout()
                sent[session.id.uuidString] = session.version
                UserDefaults.standard.set(sent, forKey: sentKey)
            }
            for id in changes.delete {
                let mine = HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncIdentifier, allowedValues: [id])
                _ = try await store.deleteObjects(of: HKObjectType.workoutType(), predicate: mine)
                sent[id] = nil
                UserDefaults.standard.set(sent, forKey: sentKey)
            }
            UserDefaults.standard.removeObject(forKey: sendErrorKey)
        } catch {
            guard !Task.isCancelled, !(error is CancellationError) else { return }
            logger.error("Workouts were not sent to Health: \(error.localizedDescription, privacy: .public)")
            UserDefaults.standard.set(error.localizedDescription, forKey: sendErrorKey)
        }
    }

    /// The stretches of sleep recorded in Health.
    private static func asleep(from start: Date) async throws -> [(start: Date, end: Date)] {
        let query = HKSampleQueryDescriptor(predicates: [.categorySample(type: sleep, predicate: HKQuery.predicateForSamples(withStart: start, end: nil))],
                                            sortDescriptors: [SortDescriptor(\.startDate)])
        let values = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
        return try await query.result(for: store)
            .filter { values.contains($0.value) }
            .map { ($0.startDate, $0.endDate) }
    }

    private static func weights(from start: Date) async throws -> [(date: Date, kg: Double)] {
        let query = HKSampleQueryDescriptor(predicates: [.quantitySample(type: weight, predicate: HKQuery.predicateForSamples(withStart: start, end: nil))],
                                            sortDescriptors: [SortDescriptor(\.startDate)])
        return try await query.result(for: store).map {
            ($0.startDate, $0.quantity.doubleValue(for: .gramUnit(with: .kilo)))
        }
    }
}

/// While the app is in front, what Health gets comes in at once. Workouts go out after a change.
struct HealthSyncing: ViewModifier {
    let store: WorkoutStore?
    @Environment(\.scenePhase) private var phase
    @AppStorage(HealthSync.sinceKey) private var since = 0.0

    private struct Arrival: Equatable { let isReady: Bool; let isActive: Bool; let since: Double; let workout: UUID? }
    private struct Departure: Equatable { let data: TrainingData?; let isActive: Bool; let since: Double }

    func body(content: Content) -> some View {
        content
            // A workout that starts asks again, as it gets last night's sleep.
            .task(id: Arrival(isReady: store != nil, isActive: phase == .active, since: since, workout: store?.active?.id)) {
                guard phase == .active, since > 0, let store else { return }
                await HealthSync.follow(into: store)
            }
            .task(id: Departure(data: store?.data, isActive: phase == .active, since: since)) {
                // Waits for a pause, so logging several sets sends once.
                try? await Task.sleep(for: .seconds(3))
                guard !Task.isCancelled, phase == .active, since > 0, let store else { return }
                await HealthSync.send(store.data)
            }
    }
}

/// The switch in Settings.
struct HealthSettingsSection: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @AppStorage(HealthSync.sinceKey) private var since = 0.0
    @AppStorage(HealthSync.checkedKey) private var checked = 0.0
    @AppStorage(HealthSync.seenWeightsKey) private var weights = 0
    @AppStorage(HealthSync.seenNightsKey) private var nights = 0
    @AppStorage(HealthSync.errorKey) private var problem: String?
    @AppStorage(HealthSync.sendErrorKey) private var sendProblem: String?
    @State private var error: String?

    var body: some View {
        if HealthSync.isAvailable {
            Section {
                Toggle(isOn: Binding(get: { since > 0 }, set: { turn($0) })) {
                    IconLabel(language.text("Sync with Apple Health", "Համաժամել Apple Health-ի հետ"), systemImage: "heart.fill")
                }.accessibilityIdentifier("sync-health")
                if since > 0 {
                    AdaptiveRow {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(checkedText)
                            Text(foundText).font(.footnote).foregroundStyle(Color.secondaryText)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        Button(language.text("Check now", "Ստուգել հիմա")) { Task { await HealthSync.receive(into: store) } }
                            .buttonStyle(.bordered).accessibilityIdentifier("check-health")
                    }
                }
                if let error = error ?? (since > 0 ? problem : nil) { Text(error).font(.footnote).foregroundStyle(.red) }
                if since > 0, let sendProblem {
                    Text(language.text("Workouts were not sent to Health: ", "Մարզումները չուղարկվեցին Health՝ ") + sendProblem).font(.footnote).foregroundStyle(.red)
                }
            } header: {
                Text("Apple Health")
            } footer: {
                Text(language.text("Finished workouts go to Health. Body weight, sleep and your watch’s heart rate come from it. What Health may share is set in the Health app.",
                                   "Ավարտված մարզումներն ուղարկվում են Health։ Այնտեղից գալիս են մարմնի քաշը, քունը և ժամացույցի չափած սրտի զարկը։ Թույլտվությունները կարգավորվում են Health հավելվածում։"))
            }
        }
    }

    private var checkedText: String {
        guard checked > 0 else { return language.text("Not checked yet", "Դեռ չի ստուգվել") }
        let time = Date(timeIntervalSince1970: checked).formatted(Date.FormatStyle(locale: language.locale).day().month(.abbreviated).hour().minute())
        return language.text("Checked \(time)", "Ստուգվել է՝ \(time)")
    }

    /// Health does not say when it may not share something. It only shows nothing, so that is what is explained.
    private var foundText: String {
        guard checked > 0 else { return language.text("Weight and sleep come in while the app is open.", "Քաշն ու քունը գալիս են, երբ հավելվածը բաց է։") }
        let found = language.text("In the last 90 days: weight on \(weights) days, sleep on \(nights).", "Վերջին 90 օրում՝ քաշ \(weights) օր, քուն \(nights) օր։")
        guard weights == 0 || nights == 0 else { return found }
        return found + " " + language.text("If Health has more, allow it there: your picture, Apps, Amoor.", "Եթե Health-ում ավելին կա, թույլատրիր այնտեղ՝ քո նկարը, Apps, Amoor։")
    }

    private func turn(_ on: Bool) {
        error = nil
        guard on else { since = 0; return }
        Task {
            do { try await HealthSync.requestAccess(); HealthSync.forgetTaken(); since = Date().timeIntervalSince1970 }
            catch { self.error = error.localizedDescription }
        }
    }
}
