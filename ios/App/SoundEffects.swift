import AVFoundation

/// Short, quiet sounds for moments when nobody looks at the screen. They play along with music and follow the silent switch.
enum SoundEffect: String, CaseIterable, Sendable {
    case countdownTick = "countdown-tick", setLogged = "set-logged", exerciseDone = "exercise-done", workoutDone = "workout-done", timerDone = "timer-done", workoutStarted = "workout-start"

    /// Loads the sounds before they are needed, because the first one would come late.
    static func prepare() { if isOn { Task { await SoundPlayer.shared.prepare() } } }
    func play() { if Self.isOn { Task { await SoundPlayer.shared.play(self) } } }

    private static var isOn: Bool { !isTesting && WorkoutPreference.isOn(WorkoutPreference.playsSound) }
    /// Test machines have no audio device, and waiting for one takes seconds.
    private static let isTesting = UITestSupport.storeID != nil || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
}

/// Works away from the main thread, because starting audio can take a moment.
private actor SoundPlayer {
    static let shared = SoundPlayer()
    private var players: [SoundEffect: AVAudioPlayer] = [:]

    func prepare() {
        guard players.isEmpty else { return }
        // The default category would stop the user's music.
        guard (try? AVAudioSession.sharedInstance().setCategory(.ambient)) != nil else { return }
        for effect in SoundEffect.allCases {
            guard let file = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav"), let player = try? AVAudioPlayer(contentsOf: file) else { continue }
            player.prepareToPlay()
            players[effect] = player
        }
    }

    func play(_ effect: SoundEffect) {
        prepare()
        guard let player = players[effect] else { return }
        player.currentTime = 0
        player.play()
    }
}
