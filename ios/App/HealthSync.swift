import HealthKit
import SwiftUI
import TrainingCore
import os

/// Keeps Apple Health and the app in step, once the user turns it on: finished workouts and body weight go to
/// Health, and body weight and heart rate come back. A watch reaches the app this way.
enum HealthSync {
    /// When the user turned syncing on, as seconds since 1970. Zero while it is off.
    static let sinceKey = "health.since"
    private static let sentKey = "health.sentWorkouts", sentWeightsKey = "health.sentWeights", takenKey = "health.takenWeights"
    private static let store = HKHealthStore()
    private static let logger = Logger(subsystem: "com.tigran.traininglog", category: "Health")

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }
    private static var since: Date? {
        let seconds = UserDefaults.standard.double(forKey: sinceKey)
        return seconds > 0 ? Date(timeIntervalSince1970: seconds) : nil
    }
    private static let weight = HKQuantityType(.bodyMass), heart = HKQuantityType(.heartRate)

    static func requestAccess() async throws {
        try await store.requestAuthorization(toShare: [HKObjectType.workoutType(), weight], read: [heart, weight])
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

    /// Sends what Health lacks and returns the weights it has for days the app knows nothing about.
    static func sync(_ data: TrainingData) async -> [String: Double] {
        guard isAvailable, let since else { return [:] }
        await sendWorkouts(data, since: since)
        await sendWeights(data, since: since)
        return await newWeights(data)
    }

    /// Call once the weights are stored in the app.
    static func took(_ days: some Sequence<String>) {
        let defaults = UserDefaults.standard
        let taken = Set(defaults.stringArray(forKey: takenKey) ?? []).union(days)
        defaults.set(taken.sorted(), forKey: takenKey)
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
            let weights = await HealthSync.sync(store.data)
            guard !Task.isCancelled, !weights.isEmpty else { return }
            let stored = store.updateData { data in
                for (day, kg) in weights {
                    let record = try MetricService().record(kind: .weights, date: day, values: ["kg": String(kg)])
                    data.setRecord(record, id: day, collection: MetricKind.weights.rawValue)
                }
            }
            if stored { HealthSync.took(weights.keys) }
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
                Text(language.text("Finished workouts and body weight go to Health. Body weight and your watch’s heart rate come back. What Health may share is set in the Health app.",
                                   "Ավարտված մարզումներն ու մարմնի քաշն ուղարկվում են Health։ Այնտեղից գալիս են մարմնի քաշը և ժամացույցի չափած սրտի զարկը։ Թույլտվությունները կարգավորվում են Health հավելվածում։"))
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
