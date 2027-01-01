import SwiftUI
import Testing
import TrainingCore
import UIKit
@testable import TrainingLog

/// The workout page in a real window, filmed while it changes. UI tests wait until everything is still, so they cannot see a flicker.
@MainActor
@Suite(.serialized)
final class ActiveWorkoutScreenTests {
    private let store: WorkoutStore
    private let model: WorkoutSessionModel
    private let window: UIWindow

    init() async throws {
        let store = try WorkoutStore(repository: LocalWorkoutRepository(inMemory: true), catalog: WorkoutStore.bundledCatalog())
        let defaults = try #require(UserDefaults(suiteName: "ActiveWorkoutScreenTests-\(UUID().uuidString)"))
        let model = WorkoutSessionModel(store: store, timer: RestTimerController(defaults: defaults, asksForAlerts: false), defaults: defaults)
        try #require(store.start())
        for exercise in store.catalog.prefix(9) { try #require(store.change { try $0.addExercise(exercise) }) }
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.windowLevel = .alert
        window.rootViewController = UIHostingController(rootView: NavigationStack { ActiveWorkoutView(store: store, model: model, language: .en) { } })
        window.isHidden = false
        (self.store, self.model, self.window) = (store, model, window)
        // The pictures of the exercises are loaded.
        try await Task.sleep(for: .seconds(3))
    }

    isolated deinit {
        window.isHidden = true
        window.rootViewController = nil
    }

    @Test func `opening another exercise shows nothing but the old and the new sets`() async throws {
        let exercises = try #require(store.active).exercises
        // The pages differ in length as well as in their names.
        for exercise in exercises[3...5] { try #require(store.change { try $0.addSet(to: exercise.id) }) }
        try await Task.sleep(for: .seconds(1))
        // Forwards and back, near and far, as the strip is tapped.
        for (turn, index) in [1, 3, 2, 7, 4, 0].enumerated() {
            let before = try frame()
            let pictures = try await film { self.model.openExercise = exercises[index].id }
            let after = try frame()
            #expect(after.strangers(between: before, and: before) > 0.002, "The next page has opened")
            for (index, picture) in pictures.enumerated() {
                let strange = picture.strangers(between: before, and: after)
                #expect(strange < 0.01, "Exercise \(turn), picture \(index): \(Int(strange * 100)) % is neither the old nor the new page")
                #expect(picture.contrast > 0.5 * min(before.contrast, after.contrast), "Exercise \(turn), picture \(index) is empty")
            }
        }
    }

    @Test func `the page is never empty when a finished exercise makes way for the next`() async throws {
        for turn in 1...5 {
            let before = try frame()
            let pictures = try await film { try self.finishNext() }
            let after = try frame()
            for (index, picture) in pictures.enumerated() {
                #expect(picture.contrast > 0.5 * min(before.contrast, after.contrast), "Exercise \(turn), picture \(index) is empty")
            }
        }
    }

    @Test func `the strip of exercises stays in place when another exercise opens`() async throws {
        // Far enough into the workout that the strip has moved on from its start.
        for _ in 0..<5 { try finishNext() }
        try await Task.sleep(for: .seconds(2))
        let strip = try findStrip(), place = left(of: strip), offset = strip.contentOffset.x
        #expect(offset > 20)
        try await film {
            try self.finishNext()
        } each: {
            let now = try self.findStrip()
            #expect(now === strip, "The strip is built anew")
            #expect(abs(self.left(of: now) - place) < 1, "The strip moves sideways")
            #expect(now.contentOffset.x > offset - 20, "The strip starts over")
        }
        #expect(strip.contentOffset.x > offset + 20, "The strip follows to the open exercise")
    }

    @Test func `logging a set leaves the strip alone and the page filled`() async throws {
        let exercise = try #require(model.nextSet).exercise
        for _ in 0..<3 { try #require(store.change { try $0.addSet(to: exercise.id) }) }
        try await Task.sleep(for: .seconds(1))
        let strip = try findStrip(), place = left(of: strip)
        for _ in 0..<3 {
            let before = try frame()
            let set = try #require(model.nextSet).set
            let pictures = try await film {
                try #require(self.model.log(set.id, in: exercise.id, weight: 20, amount: 10, rir: 2))
            } each: {
                let now = try self.findStrip()
                #expect(now === strip && abs(self.left(of: now) - place) < 1, "The strip moves")
            }
            #expect(pictures.allSatisfy { $0.contrast > 0.5 * before.contrast }, "The page is empty for a moment")
        }
    }

    // MARK: Filming

    /// Changes something and takes pictures until everything is still. Drawing them holds the app up, so hardly a frame is missed.
    @discardableResult
    private func film(_ change: () throws -> Void, each: () throws -> Void = { }) async throws -> [Frame] {
        var pictures: [Frame] = []
        try change()
        let end = Date().addingTimeInterval(1.5)
        while Date() < end || pictures.count < 10 {
            try await Task.sleep(for: .milliseconds(8))
            pictures.append(try frame())
            try each()
        }
        return pictures
    }

    /// What is on the screen now, without the strip, which moves, and the timer, which counts.
    private func frame() throws -> Frame {
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: false) }
        let strip = try findStrip(), top = strip.convert(strip.bounds, to: window).maxY
        // The edge is left out for the scroll bar.
        return try #require(Frame(image, area: CGRect(x: 0, y: top, width: window.bounds.width - 12, height: window.bounds.height - 130 - top)))
    }

    private func finishNext() throws {
        let exercise = try #require(model.nextSet).exercise
        for set in exercise.sets { try #require(model.log(set.id, in: exercise.id, weight: 20, amount: 10, rir: 2)) }
    }

    /// The left edge as it is drawn, also in the middle of an animation.
    private func left(of view: UIView) -> CGFloat {
        let shown = view.layer.presentation() ?? view.layer
        return shown.convert(shown.bounds, to: window.layer.presentation() ?? window.layer).minX
    }

    /// The only view that scrolls sideways over the whole width.
    private func findStrip() throws -> UIScrollView {
        let views = Self.scrollViews(in: window)
        return try #require(views.first { $0.bounds.width > 300 && $0.contentSize.height < 200 && $0.contentSize.width > $0.bounds.width + 50 },
                            "\(views.map { "\($0.bounds) \($0.contentSize)" })")
    }

    private static func scrollViews(in view: UIView) -> [UIScrollView] {
        ((view as? UIScrollView).map { [$0] } ?? []) + view.subviews.flatMap(scrollViews)
    }

    /// A small grey picture.
    private struct Frame {
        let pixels: [UInt8]

        init?(_ image: UIImage, area: CGRect) {
            let scale = image.scale
            guard let part = image.cgImage?.cropping(to: CGRect(x: area.minX * scale, y: area.minY * scale, width: area.width * scale, height: area.height * scale)) else { return nil }
            let width = Int(area.width / 2), height = Int(area.height / 2)
            var pixels = [UInt8](repeating: 0, count: width * height)
            pixels.withUnsafeMutableBytes { bytes in
                let context = CGContext(data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                                        space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
                context?.draw(part, in: CGRect(x: 0, y: 0, width: width, height: height))
            }
            self.pixels = pixels
        }

        /// How much is drawn on it. An empty page has none.
        var contrast: Double {
            let mean = pixels.reduce(0) { $0 + Double($1) } / Double(pixels.count)
            return pixels.reduce(0) { $0 + abs(Double($1) - mean) } / Double(pixels.count)
        }

        /// The share of points that are not between both pictures. One that fades into the other has none, one that moves or flashes has many.
        func strangers(between a: Frame, and b: Frame) -> Double {
            guard pixels.count == a.pixels.count, pixels.count == b.pixels.count else { return 1 }
            let count = pixels.indices.count { Int(pixels[$0]) < Int(min(a.pixels[$0], b.pixels[$0])) - 24 || Int(pixels[$0]) > Int(max(a.pixels[$0], b.pixels[$0])) + 24 }
            return Double(count) / Double(pixels.count)
        }
    }
}
