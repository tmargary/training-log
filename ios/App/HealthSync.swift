import HealthKit
import SwiftUI
import TrainingCore
import os

/// Keeps Apple Health and the app in step, once the user turns it on: finished workouts and body weight go to
/// Health, and body weight, sleep and heart rate come back. A watch reaches the app this way.
enum HealthSync {
    /// When the user turned syncing on, as seconds since 1970. Zero while it is off.
    static let sinceKey = "health.since"
    private static let sentKey = "health.sentWorkouts", sentWeightsKey = "health.sentWeights", takenKey = "health.takenWeights"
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
        try await store.requestAuthorization(toShare: [HKObjectType.workoutType(), weight], read: [heart, weight, sleep])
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

    /// Sends what Health lacks and returns what it has that the app does not.
    static func sync(_ data: TrainingData) async -> Incoming {
        guard isAvailable, let since else { return Incoming() }
        // Asks only about a kind of data added since syncing was turned on.
        try? await requestAccess()
        await sendWorkouts(data, since: since)
        await sendWeights(data, since: since)
        return Incoming(weights: await newWeights(data), nights: await newNights(data))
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
                let record = try MetricService().record(kind: .weights, date: day, values: ["kg": String(kg)])
                data.setRecord(record, id: day, collection: MetricKind.weights.rawValue)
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

    private static func took(_ values: some Sequence<String>, key: String) {
        let defaults = UserDefaults.standard
        defaults.set(Set(defaults.stringArray(forKey: key) ?? []).union(values).sorted(), forKey: key)
    }

    private static func sendWorkouts(_ data: TrainingData, since: Date) async {
        var sent = UserDefaults.standard.dictionary(forKey: sentKey) as? [String: Int] ?? [:]
        let changes = HealthExchange.changes(in: data, since: since, sent: sent)
        do {
            for session in changes.save {
                let configuration = HKWorkoutConfiguration()
                configuration.activityType = .traditionalStrengthTraining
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
        } catch { logger.error("Workouts were not sent to Health: \(error.localizedDescription, privacy: .public)") }
    }

    /// The app's weights since syncing began, for days on which nothing else weighed in.
    private static func sendWeights(_ data: TrainingData, since: Date) async {
        var sent = UserDefaults.standard.dictionary(forKey: sentWeightsKey) as? [String: Double] ?? [:]
        let taken = Set(UserDefaults.standard.stringArray(forKey: takenKey) ?? [])
        let first = MetricService.day(since)
        for point in data.series(.weights, field: "kg") where point.day >= first && !taken.contains(point.day) && sent[point.day] != point.value {
            guard let day = MetricService.date(point.day) else { continue }
            let noon = min(day.addingTimeInterval(12 * 3600), Date())
            do {
                if sent[point.day] == nil, try await weights(from: day, to: day.addingTimeInterval(86_399)).contains(where: { !$0.own }) { continue }
                let sample = HKQuantitySample(type: weight, quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: point.value), start: noon, end: noon,
                                              metadata: [HKMetadataKeySyncIdentifier: "weight." + point.day, HKMetadataKeySyncVersion: Int(Date().timeIntervalSince1970)])
                try await store.save(sample)
                sent[point.day] = point.value
                UserDefaults.standard.set(sent, forKey: sentWeightsKey)
            } catch { logger.error("A weight was not sent to Health: \(error.localizedDescription, privacy: .public)") }
        }
    }

    private static func newWeights(_ data: TrainingData) async -> [String: Double] {
        let now = Date()
        guard let samples = try? await weights(from: now.addingTimeInterval(-90 * 86_400), to: now) else { return [:] }
        let taken = Set(UserDefaults.standard.stringArray(forKey: takenKey) ?? [])
        return HealthExchange.newWeights(samples.filter { !$0.own }.map { ($0.date, $0.kg) }, in: data, taken: taken)
    }

    private static func newNights(_ data: TrainingData) async -> [String: Double] {
        let now = Date()
        let query = HKSampleQueryDescriptor(predicates: [.categorySample(type: sleep, predicate: HKQuery.predicateForSamples(withStart: now.addingTimeInterval(-90 * 86_400), end: now))],
                                            sortDescriptors: [SortDescriptor(\.startDate)])
        guard let samples = try? await query.result(for: store) else { return [:] }
        let asleep = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
        let nights = HealthExchange.nights(samples.filter { asleep.contains($0.value) }.map { ($0.startDate, $0.endDate) })
        let taken = Set(UserDefaults.standard.stringArray(forKey: takenNightsKey) ?? [])
        return HealthExchange.newNights(nights, in: data, taken: taken)
    }

    private static func weights(from start: Date, to end: Date) async throws -> [(date: Date, kg: Double, own: Bool)] {
        let query = HKSampleQueryDescriptor(predicates: [.quantitySample(type: weight, predicate: HKQuery.predicateForSamples(withStart: start, end: end))],
                                            sortDescriptors: [SortDescriptor(\.startDate)])
        return try await query.result(for: store).map {
            ($0.startDate, $0.quantity.doubleValue(for: .gramUnit(with: .kilo)), $0.sourceRevision.source == HKSource.default())
        }
    }
}

/// Syncs after a change and when the app comes to the front, which is when a watch may have added something.
struct HealthSyncing: ViewModifier {
    let store: WorkoutStore?
    @Environment(\.scenePhase) private var phase
    @AppStorage(HealthSync.sinceKey) private var since = 0.0

    private struct Trigger: Equatable { let data: TrainingData?; let isActive: Bool; let since: Double }

    func body(content: Content) -> some View {
        content.task(id: Trigger(data: store?.data, isActive: phase == .active, since: since)) {
            // Waits for a pause, so logging several sets sends once.
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled, phase == .active, since > 0, let store else { return }
            let incoming = await HealthSync.sync(store.data)
            guard !Task.isCancelled else { return }
            HealthSync.keep(incoming, in: store)
        }
    }
}

/// The switch in Settings.
struct HealthSettingsSection: View {
    let language: TrainingLanguage
    @AppStorage(HealthSync.sinceKey) private var since = 0.0
    @State private var error: String?

    var body: some View {
        if HealthSync.isAvailable {
            Section {
                Toggle(isOn: Binding(get: { since > 0 }, set: { turn($0) })) {
                    IconLabel(language.text("Sync with Apple Health", "Համաժամել Apple Health-ի հետ"), systemImage: "heart.fill")
                }.accessibilityIdentifier("sync-health")
                if let error { Text(error).font(.footnote).foregroundStyle(Color.secondaryText) }
            } header: {
                Text("Apple Health")
            } footer: {
                Text(language.text("Finished workouts and body weight go to Health. Body weight, sleep and your watch’s heart rate come back. What Health may share is set in the Health app.",
                                   "Ավարտված մարզումներն ու մարմնի քաշն ուղարկվում են Health։ Այնտեղից գալիս են մարմնի քաշը, քունը և ժամացույցի չափած սրտի զարկը։ Թույլտվությունները կարգավորվում են Health հավելվածում։"))
            }
        }
    }

    private func turn(_ on: Bool) {
        error = nil
        guard on else { since = 0; return }
        Task {
            do { try await HealthSync.requestAccess(); since = Date().timeIntervalSince1970 }
            catch { self.error = error.localizedDescription }
        }
    }
}
