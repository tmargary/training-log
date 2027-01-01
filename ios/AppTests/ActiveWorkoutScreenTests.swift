import SwiftUI
import Testing
import TrainingCore
import UIKit
@testable import TrainingLog

/// The workout page in a real window, looked at while it changes. UI tests wait until everything is still, so they cannot see this.
@MainActor
struct ActiveWorkoutScreenTests {
    private let store: WorkoutStore
    private let model: WorkoutSessionModel

    init() throws {
        store = try WorkoutStore(repository: LocalWorkoutRepository(inMemory: true), catalog: WorkoutStore.bundledCatalog())
        let defaults = try #require(UserDefaults(suiteName: "ActiveWorkoutScreenTests-\(UUID().uuidString)"))
        model = WorkoutSessionModel(store: store, timer: RestTimerController(defaults: defaults, asksForAlerts: false), defaults: defaults)
    }

    @Test func `the strip of exercises stays in place when another exercise opens`() async throws {
        #expect(store.start())
        for exercise in store.catalog.prefix(9) { try #require(store.change { try $0.addExercise(exercise) }) }
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.windowLevel = .alert
        window.rootViewController = UIHostingController(rootView: NavigationStack { ActiveWorkoutView(store: store, model: model, language: .en) { } })
        window.isHidden = false
        defer { window.isHidden = true }
        // Far enough into the workout that the strip has moved on from its start.
        for _ in 0..<5 { try finishNext() }
        try await Task.sleep(for: .seconds(2))
        let strip = try #require(Self.strip(in: window), "\(Self.scrollViews(in: window).map { "\($0.bounds) \($0.contentSize)" })")
        let place = strip.convert(strip.bounds, to: window), offset = strip.contentOffset.x
        #expect(offset > 20)

        try finishNext()
        for _ in 0..<40 {
            try await Task.sleep(for: .milliseconds(16))
            let now = try #require(Self.strip(in: window))
            #expect(now === strip, "The strip is built anew")
            let shown = now.layer.presentation() ?? now.layer
            #expect(abs(shown.convert(shown.bounds, to: window.layer.presentation() ?? window.layer).minX - place.minX) < 1, "The strip moves sideways")
            #expect(now.contentOffset.x > offset - 20, "The strip starts over")
        }
        #expect(strip.contentOffset.x > offset + 20, "The strip follows to the open exercise")
    }

    private func finishNext() throws {
        let exercise = try #require(model.nextSet).exercise
        for set in exercise.sets { try #require(model.log(set.id, in: exercise.id, weight: 20, amount: 10, rir: 2)) }
    }

    /// The only view that scrolls sideways over the whole width.
    private static func strip(in window: UIWindow) -> UIScrollView? {
        scrollViews(in: window).first { $0.bounds.width > 300 && $0.contentSize.height < 200 && $0.contentSize.width > $0.bounds.width + 50 }
    }

    private static func scrollViews(in view: UIView) -> [UIScrollView] {
        ((view as? UIScrollView).map { [$0] } ?? []) + view.subviews.flatMap(scrollViews)
    }
}
