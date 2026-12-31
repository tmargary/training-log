import AVFoundation
import Foundation
import SwiftUI
import Testing
import TrainingCore
import UserNotifications
@testable import TrainingLog

/// What the app hands to the system, which answers a mistake by showing nothing. These tests run inside the built app.
@MainActor
struct SystemHandOffTests {
    // MARK: The built app

    @Test func `the app may show Live Activities and read Health`() {
        let info = Bundle.main.infoDictionary ?? [:]
        #expect(info["NSSupportsLiveActivities"] as? Bool == true)
        #expect((info["NSHealthShareUsageDescription"] as? String)?.isEmpty == false)
        #expect((info["NSHealthUpdateUsageDescription"] as? String)?.isEmpty == false)
    }

    @Test func `the app contains the widget that draws the Lock Screen`() throws {
        let plugIns = try #require(Bundle.main.builtInPlugInsURL)
        let widget = try #require(try FileManager.default.contentsOfDirectory(at: plugIns, includingPropertiesForKeys: nil).compactMap(Bundle.init(url:))
            .first { ($0.infoDictionary?["NSExtension"] as? [String: Any])?["NSExtensionPointIdentifier"] as? String == "com.apple.widgetkit-extension" })
        let app = try #require(Bundle.main.bundleIdentifier)
        // The system ignores an extension that does not belong to its app.
        #expect(widget.bundleIdentifier?.hasPrefix(app + ".") == true)
        for key in ["CFBundleVersion", "CFBundleShortVersionString"] {
            #expect(widget.infoDictionary?[key] as? String == Bundle.main.infoDictionary?[key] as? String, "\(key)")
        }
        let system = try #require(widget.infoDictionary?["MinimumOSVersion"] as? String)
        #expect(system == Bundle.main.infoDictionary?["MinimumOSVersion"] as? String)
    }

    @Test(arguments: SoundEffect.allCases) func `every sound can be played, also by an alert`(_ effect: SoundEffect) throws {
        let file = try AVAudioFile(forReading: try #require(Bundle.main.url(forResource: effect.rawValue, withExtension: "wav")))
        // The system replaces an alert's sound when it is not at the top of the app or takes 30 seconds.
        #expect(Double(file.length) / file.fileFormat.sampleRate < 30 && file.length > 0)
        #expect(FileManager.default.fileExists(atPath: Bundle.main.bundleURL.appending(path: effect.rawValue + ".wav").path))
    }

    // MARK: Buttons outside the app

    @Test func `the buttons on the Lock Screen reach the running app`() {
        #expect(WorkoutIntentHandler.current === WorkoutSessionModel.shared)
    }

    @Test func `the buttons of an alert are known to the system`() async throws {
        let center = UNUserNotificationCenter.current()
        #expect(center.delegate === RestNotifications.shared)
        RestNotifications.shared.register(language: .hy)
        defer { RestNotifications.shared.register() }
        var known: [String: [String]] = [:]
        // The system takes the buttons over in its own time.
        for _ in 0..<50 {
            known = await withCheckedContinuation { answer in
                center.getNotificationCategories { @Sendable categories in
                    answer.resume(returning: Dictionary(uniqueKeysWithValues: categories.map { ($0.identifier, $0.actions.map(\.title)) }))
                }
            }
            if known[RestNotifications.loggable]?.first == "Գրանցել մոտեցումը" { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(known[RestNotifications.loggable] == ["Գրանցել մոտեցումը", "+30 վ"])
        #expect(known[RestNotifications.plain] == ["+30 վ"])
    }

    // MARK: The Lock Screen

    private static let states: [(String, WorkoutActivityAttributes.ContentState)] = ["en", "hy"].flatMap { language -> [(String, WorkoutActivityAttributes.ContentState)] in
        let name = language == "hy" ? "Թեք նստարանին հանտելներով մամլում մեկ ձեռքով" : "Single-Arm Incline Dumbbell Bench Press With Pause"
        let start = Date.now, end = Date.now.addingTimeInterval(90)
        func state(_ exercise: String?, setID: String?, end: Date?, isHold: Bool = false) -> WorkoutActivityAttributes.ContentState {
            .init(exercise: exercise, detail: exercise.map { _ in language == "hy" ? "Մոտեցում 3/4 · 60 կգ × 8" : "Set 3 of 4 · 60 kg × 8" }, setID: setID, loggedSets: 12, totalSets: 24,
                  restStart: end == nil ? nil : start, restEnd: end, isHold: isHold, language: language)
        }
        return [("resting", state(name, setID: "1", end: end)), ("holding", state(name, setID: "1", end: end, isHold: true)), ("waiting", state(name, setID: "1", end: nil)),
                ("rest over", state(name, setID: "1", end: start.addingTimeInterval(-5))), ("without values", state(name, setID: nil, end: nil)), ("all logged", state(nil, setID: nil, end: nil))]
            .map { ("\(language) \($0.0)", $0.1) }
    }

    @Test func `the Lock Screen view is drawn and never cut off`() throws {
        for (name, state) in Self.states {
            for size in [DynamicTypeSize.xSmall, .large, .xLarge, .accessibility5] {
                let view = WorkoutActivityLockScreen(state: state, isStale: false).environment(\.dynamicTypeSize, size)
                let height = UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: 343, height: CGFloat.greatestFiniteMagnitude)).height
                #expect(height > 60 && height <= WorkoutActivityLockScreen.greatestHeight, "\(name) at \(size) is \(height) points high")
            }
            let picture = try #require(ImageRenderer(content: WorkoutActivityLockScreen(state: state, isStale: false).frame(width: 343)).cgImage, "\(name)")
            #expect(Self.paintedPixels(of: picture) > 500, "\(name) is blank")
        }
    }

    private static func paintedPixels(of image: CGImage) -> Int {
        let width = image.width, height = image.height
        var alphas = [UInt8](repeating: 0, count: width * height)
        alphas.withUnsafeMutableBytes { bytes in
            let context = CGContext(data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                                    space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue)
            context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return alphas.count(where: { $0 > 128 })
    }

    // MARK: Apple Health

    @Test func `what comes from Health is stored once, and the running workout gets last night's sleep`() throws {
        HealthSync.forgetTaken()
        defer { HealthSync.forgetTaken() }
        let store = try WorkoutStore(repository: LocalWorkoutRepository(inMemory: true), catalog: WorkoutStore.bundledCatalog())
        #expect(store.start())
        let today = MetricService.day(try #require(store.active).startedAt)
        HealthSync.keep(HealthSync.Incoming(weights: [today: 74.5], nights: [today: 7.25]), in: store)
        #expect(store.data.records(MetricKind.weights.rawValue)[today]?["kg"].number == 74.5)
        #expect(store.data.records(MetricKind.sleep.rawValue)[today]?["hours"].number == 7.25)
        #expect(store.active?.sleepHours == 7.25)
        // What the user takes out of the workout does not come back with the next look into Health.
        let workout = try #require(store.active).id
        #expect(store.edit(workout) { try $0.updateVitals(bodyWeightKg: nil, sleepHours: nil) })
        HealthSync.keep(HealthSync.Incoming(nights: [today: 7.25]), in: store)
        #expect(store.active?.sleepHours == nil)
    }
}
