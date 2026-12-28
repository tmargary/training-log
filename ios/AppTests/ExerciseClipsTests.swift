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
        let shown = Set(store.builtInExercises.compactMap { store.clip(for: $0.id)?.lastPathComponent })
        #expect(!clips.isEmpty)
        #expect(Set(clips).subtracting(shown).isEmpty)
    }

    @Test func `a clip is square and silent`() async throws {
        let clip = AVURLAsset(url: try #require(store.clip(for: "bench")))
        let picture = try #require(try await clip.loadTracks(withMediaType: .video).first), size = try await picture.load(.naturalSize)
        #expect(size.width == size.height && size.width > 0)
        #expect(try await clip.loadTracks(withMediaType: .audio).isEmpty)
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

    @Test func `the user's own picture comes before the clip`() {
        let own = ExerciseLibraryService.picturePrefix + "AA=="
        #expect(store.updateData { $0.setRecord(.object(["name": .string("My bench"), "frames": .array([.string(own)])]), id: "custom-bench", collection: "exercises") })
        #expect(store.clip(for: "custom-bench") == nil && store.picture(of: "custom-bench") == own)
    }

    @Test(arguments: ["", "custom-stone", "../bench", "a/bench"])
    func `other exercises keep their pictures`(id: String) { #expect(store.clip(for: id) == nil) }
}
