import AVFoundation
import SwiftUI
import TrainingCore

/// The app's own clips of exercises, one repetition each. `exercise-animations/make.py --app` draws them into `Clips`,
/// and an exercise without one shows its pictures.
enum ExerciseClips {
    /// Exercises that look exactly the same share a clip.
    private static let shared: [String: String] = {
        guard let file = Bundle.main.url(forResource: "ExerciseClips", withExtension: "json"), let data = try? Data(contentsOf: file) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }()

    static func url(for exercise: String) -> URL? {
        let name = shared[exercise] ?? exercise
        // Identifiers of imported exercises can hold anything, and a path separator must never reach the file system.
        return name.isEmpty || name.contains("/") ? nil : Bundle.main.url(forResource: name, withExtension: "mp4")
    }
}

extension WorkoutStore {
    /// The clip of an exercise, or of the one whose pictures it borrows, also when older records use another name for it.
    /// The user's own pictures come first.
    func clip(for id: String) -> URL? {
        guard data.chosenPictures(of: id).isEmpty else { return nil }
        return ExerciseClips.url(for: data.pictureSource(of: id) ?? id) ?? ExerciseClips.url(for: ExerciseHistory(aliases: aliases).canonical(id))
    }

    /// What a small picture of an exercise shows: a moment of its clip, or its first picture.
    func picture(of id: String) -> String? { clip(for: id)?.lastPathComponent ?? profile(for: id)?.frames.first }
}

/// Repeats a clip without a gap. While it is paused, it shows the position it stopped in, at first the start of the exercise.
struct LoopingClip: View {
    let url: URL
    let isPlaying: Bool
    @State private var loop: ClipLoop?
    @State private var isVisible = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Color.clipBackground
            if let loop { ClipSurface(player: loop.player) }
        }
        .aspectRatio(1, contentMode: .fit)
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
        .task {
            guard loop == nil else { return }
            await SoundEffect.keepMusicPlaying()
            loop = ClipLoop(url: url)
        }
        // The system pauses a clip when the app leaves the screen, and it does not go on by itself.
        .onChange(of: [loop != nil, isPlaying, isVisible, scenePhase == .active], initial: true) { _, conditions in
            if conditions.allSatisfy({ $0 }) { loop?.player.play() } else { loop?.player.pause() }
        }
    }
}

@MainActor
private final class ClipLoop {
    let player = AVQueuePlayer()
    private let looper: AVPlayerLooper

    init(url: URL) {
        player.isMuted = true
        player.allowsExternalPlayback = false
        // The screen may go dark on an exercise's page as on any other.
        player.preventsDisplaySleepDuringVideoPlayback = false
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
    }
}

private struct ClipSurface: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> Surface { Surface() }
    func updateUIView(_ view: Surface, context: Context) { (view.layer as? AVPlayerLayer)?.player = player }

    final class Surface: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
    }
}

/// The clip of an exercise with a button that pauses it. Starts paused when Reduce Motion is on.
struct ExerciseClipPlayer: View {
    let title: String
    let url: URL
    let playLabel: String
    let pauseLabel: String
    @State private var playing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            LoopingClip(url: url, isPlaying: playing)
                .accessibilityElement(children: .ignore).accessibilityLabel(title).accessibilityAddTraits(.isImage)
                .accessibilityIdentifier("exercise-clip")
            PlaybackButton(playing: $playing, playLabel: playLabel, pauseLabel: pauseLabel)
        }
        .onAppear { playing = !reduceMotion }
    }
}

struct PlaybackButton: View {
    @Binding var playing: Bool
    let playLabel: String
    let pauseLabel: String

    var body: some View {
        Button(playing ? pauseLabel : playLabel, systemImage: playing ? "pause.fill" : "play.fill") { playing.toggle() }
            .labelStyle(.iconOnly).frame(minWidth: 44, minHeight: 44).buttonStyle(.glass)
            .contentTransition(.symbolEffect(.replace))
    }
}
