import AVFoundation
import Foundation
import Testing
import TrainingCore
@testable import TrainingLog

@MainActor
struct ExerciseClipsTests {
    private let store: WorkoutStore

    init() throws { store = try WorkoutStore(repository: LocalWorkoutRepository(inMemory: true), catalog: WorkoutStore.bundledCatalog()) }

    @Test func `every clip in the app belongs to an exercise`() throws {
        let clips = try #require(Bundle.main.urls(forResourcesWithExtension: "mp4", subdirectory: nil)).map(\.lastPathComponent)
        let shown = Set(store.builtInExercises.flatMap { [store.clip(for: $0.id)] + store.mistakes(of: $0.id).map(\.url) }.compactMap { $0?.lastPathComponent })
        #expect(!clips.isEmpty)
        #expect(Set(clips).subtracting(shown).isEmpty)
    }

    @Test func `a clip is square and silent`() async throws {
        let clip = AVURLAsset(url: try #require(store.clip(for: "bench")))
        let picture = try #require(try await clip.loadTracks(withMediaType: .video).first), size = try await picture.load(.naturalSize)
        #expect(size.width == size.height && size.width > 0)
        #expect(try await clip.loadTracks(withMediaType: .audio).isEmpty)
    }

    @Test func `every mistake is explained and belongs to an exercise with a clip`() {
        #expect(!ExerciseMistake.all.isEmpty)
        for (exercise, mistakes) in ExerciseMistake.all {
            #expect(!mistakes.isEmpty && store.clip(for: exercise)?.lastPathComponent == exercise + ".mp4", "\(exercise)")
            for mistake in mistakes {
                #expect(mistake.clip.hasPrefix(exercise + "--"))
                #expect([mistake.titleEn, mistake.titleHy, mistake.effectEn, mistake.effectHy, mistake.fixEn, mistake.fixHy].allSatisfy { !$0.isEmpty }, "\(mistake.clip)")
            }
        }
    }

    @Test func `a mistake moves in step with the right movement`() async throws {
        #expect(!store.mistakes(of: "bench").isEmpty)
        for (exercise, _) in ExerciseMistake.all {
            let right = try await AVURLAsset(url: try #require(store.clip(for: exercise))).load(.duration)
            for mistake in store.mistakes(of: exercise) {
                let wrong = try await AVURLAsset(url: try #require(mistake.url)).load(.duration)
                #expect(abs(right.seconds - wrong.seconds) < 0.001, "\(mistake.clip)")
            }
        }
    }

    @Test func `exercises that share a clip share its mistakes`() {
        #expect(store.mistakes(of: "repdb-machine-chest-fly").map(\.clip) == store.mistakes(of: "pec_deck").map(\.clip))
        #expect(store.mistakes(of: "custom-stone").isEmpty)
    }

    @Test func `an own exercise shows the clip of the one whose pictures it borrows`() {
        #expect(store.updateData { $0.setRecord(.object(["name": .string("My bench"), "picturesOf": .string("bench")]), id: "custom-bench", collection: "exercises") })
        #expect(store.clip(for: "custom-bench") != nil && store.clip(for: "custom-bench") == store.clip(for: "bench"))
    }

    @Test func `a small picture comes from the clip`() async throws {
        let name = try #require(store.picture(of: "bench"))
        #expect(name == "bench.mp4")
        #expect(await ExerciseImages.image(named: name) != nil)
    }

    /// Lists showed no picture of an exercise whose clip was over too soon.
    @Test func `the shortest clips have a small picture and go round`() async throws {
        var clips: [(seconds: Double, url: URL)] = []
        for url in try #require(Bundle.main.urls(forResourcesWithExtension: "mp4", subdirectory: nil)) {
            clips.append((try await AVURLAsset(url: url).load(.duration).seconds, url))
        }
        for (seconds, url) in clips.sorted(by: { $0.seconds < $1.seconds }).prefix(20) {
            let name = url.lastPathComponent
            #expect(seconds > 1.9, "\(name)")
            #expect(await ExerciseImages.image(named: name) != nil, "\(name)")
        }
        for id in ["repdb-cycling", "repdb-air-bike", "repdb-jump-rope"] {
            let loop = ClipLoop(urls: [try #require(store.clip(for: id))])
            loop.play()
            var waits = 0
            while loop.loopers[0].loopCount < 2, waits < 200 { try await Task.sleep(for: .milliseconds(100)); waits += 1 }
            #expect(loop.loopers[0].loopCount >= 2, "\(id)")
            loop.pause()
        }
    }

    @Test func `the user's own picture comes before the clip`() {
        let own = ExerciseLibraryService.picturePrefix + "AA=="
        #expect(store.updateData { $0.setRecord(.object(["name": .string("My bench"), "frames": .array([.string(own)])]), id: "custom-bench", collection: "exercises") })
        #expect(store.clip(for: "custom-bench") == nil && store.picture(of: "custom-bench") == own)
        #expect(store.mistakes(of: "custom-bench").isEmpty)
    }

    @Test(arguments: ["", "custom-stone", "../bench", "a/bench"])
    func `other exercises keep their pictures`(id: String) { #expect(store.clip(for: id) == nil) }
}
