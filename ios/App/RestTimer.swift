import SwiftUI
import TrainingCore
import UserNotifications

/// Platform notification handling stays outside workout entities and recommendation rules.
@MainActor
@Observable
final class RestTimerController {
    private(set) var deadline: Date?
    /// Length of the running countdown, used to draw its progress.
    private(set) var duration: TimeInterval = 0
    /// A timed set. One for both sides pauses in between so the user can turn over.
    struct Hold: Codable, Equatable {
        let setID: UUID
        let seconds: Int
        let bothSides: Bool
        /// Seconds held on the first side, once it is done.
        var firstSide: Int?
        var isSwitching = false
        /// Nothing is held during cardio. Nil in a timer stored by an earlier version.
        var isCardio: Bool?
    }
    private(set) var hold: Hold? {
        didSet { defaults.set(try? hold.map(JSONEncoder().encode), forKey: holdKey) }
    }
    var holdSetID: UUID? { hold?.setID }
    private static let switchSeconds = 5
    /// Receives the set and the seconds held.
    @ObservationIgnored var holdFinished: ((UUID, Int) -> Void)?
    @ObservationIgnored private var holding: Task<Void, Never>?
    var notificationError: String?
    private(set) var alertsEnabled = false
    /// The set an alert announces, and can log from its button.
    struct NextSetNotice {
        let id: UUID
        let text: String
        let canLog: Bool
    }
    @ObservationIgnored var nextSet: (() -> NextSetNotice?)?
    @ObservationIgnored private var scheduling: Task<Void, Never>?
    /// Whether the first countdown asks for permission to send alerts.
    private let asksForAlerts: Bool
    private let defaults: UserDefaults
    private let center: UNUserNotificationCenter
    private let key = "training.rest.deadline"
    private let durationKey = "training.rest.duration"
    private let holdKey = "training.rest.holdSet"
    private let sessionKey = "training.rest.session"
    init(defaults: UserDefaults = .standard, center: UNUserNotificationCenter = .current(), asksForAlerts: Bool = !UITestSupport.isActive) {
        self.defaults = defaults; self.center = center; self.asksForAlerts = asksForAlerts
        let stamp = defaults.double(forKey: key)
        deadline = stamp > 0 ? Date(timeIntervalSince1970: stamp) : nil
        duration = defaults.double(forKey: durationKey)
        hold = defaults.data(forKey: holdKey).flatMap { try? JSONDecoder().decode(Hold.self, from: $0) }
    }
    func refreshAlertStatus() async {
        let status = await center.notificationSettings().authorizationStatus
        alertsEnabled = status == .authorized || status == .provisional
    }
    func attach(to session: WorkoutSession?) {
        let sessionID = session?.id.uuidString
        if defaults.string(forKey: sessionKey) != sessionID { cancel() }
        defaults.set(sessionID, forKey: sessionKey)
        if let holdSetID, session?.exercises.flatMap(\.sets).contains(where: { $0.id == holdSetID && !$0.isLogged }) != true { cancel() }
        else if hold != nil, holding == nil { waitForHold() }
    }

    func startHold(_ setID: UUID, seconds: Int, bothSides: Bool, isCardio: Bool = false) {
        begin(Hold(setID: setID, seconds: seconds, bothSides: bothSides, isCardio: isCardio), for: seconds)
    }

    /// Ends the current side early.
    func finishHold() { advanceHold(early: true) }

    private func begin(_ hold: Hold, for seconds: Int) {
        let language = TrainingLanguage.current
        let title = hold.isSwitching ? language.text("Start the second side", "Սկսիր երկրորդ կողմը")
            : hold.isCardio == true ? language.text("Time is up", "Ժամանակն ավարտվեց")
            : hold.bothSides && hold.firstSide == nil ? language.text("Switch sides", "Փոխիր կողմը") : language.text("Hold finished", "Պահումն ավարտված է")
        start(seconds: seconds, title: title, hold: hold)
        waitForHold()
    }

    /// The task sleeps with the app. When the app returns after the end, it continues at once.
    private func waitForHold() {
        holding?.cancel()
        guard let deadline else { return }
        holding = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(max(0, deadline.timeIntervalSinceNow))) } catch { return }
            self?.advanceHold()
        }
    }

    private func advanceHold(early: Bool = false) {
        guard var hold, let deadline else { return }
        if hold.isSwitching {
            hold.isSwitching = false
            return begin(hold, for: hold.seconds)
        }
        let held = max(0, min(hold.seconds, hold.seconds - Int(ceil(deadline.timeIntervalSinceNow))))
        guard held > 0 else { return }
        // The alert that would sound is replaced or removed below, so the app sounds it. Returning long after the
        // end, the alert has already been heard.
        if early || deadline.timeIntervalSinceNow > -2 { Self.sound(ending: hold).play() }
        if hold.bothSides, hold.firstSide == nil {
            hold.firstSide = held
            hold.isSwitching = true
            begin(hold, for: Self.switchSeconds)
        } else {
            cancel()
            holdFinished?(hold.setID, min(hold.firstSide ?? held, held))
        }
    }
    /// Turning over, letting go and lifting again each have their own sound.
    private static func sound(ending hold: Hold?) -> SoundEffect {
        guard let hold else { return .timerDone }
        return hold.isSwitching || hold.bothSides && hold.firstSide == nil ? .switchSides : .holdDone
    }
    func startRest(seconds: Int) {
        start(seconds: seconds, title: TrainingLanguage.current.text("Rest finished", "Հանգիստն ավարտված է"))
    }
    private func start(seconds: Int, title: String, hold: Hold? = nil) {
        let end = Date().addingTimeInterval(Double(seconds))
        holding?.cancel(); holding = nil
        self.hold = hold
        duration = Double(seconds); defaults.set(duration, forKey: durationKey)
        deadline = end; defaults.set(end.timeIntervalSince1970, forKey: key)
        center.removePendingNotificationRequests(withIdentifiers: [key])
        center.removeDeliveredNotifications(withIdentifiers: [key])
        // During a hold the next set is the one being held, so the alert only names the next set after a rest.
        let notice = hold == nil ? nextSet?() : nil
        let sound = Self.sound(ending: hold)
        scheduling = Task { await scheduleAlert(at: end, title: title, sound: sound, notice: notice) }
    }
    private func scheduleAlert(at end: Date, title: String, sound: SoundEffect, notice: NextSetNotice?) async {
        if asksForAlerts, await center.notificationSettings().authorizationStatus == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
        }
        await refreshAlertStatus()
        guard alertsEnabled, deadline == end, end > .now else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.sound = WorkoutPreference.isOn(WorkoutPreference.playsSound, in: defaults) ? sound.alert : nil
        // While the app is open it sounds the end of a hold itself.
        if holdSetID != nil { content.userInfo = [RestNotifications.holdKey: true] }
        if holdSetID == nil { content.categoryIdentifier = notice?.canLog == true ? RestNotifications.loggable : RestNotifications.plain }
        if let notice {
            content.body = notice.text
            content.userInfo = [RestNotifications.setKey: notice.id.uuidString]
        }
        let request = UNNotificationRequest(identifier: key, content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: max(1, end.timeIntervalSinceNow), repeats: false))
        do { try await center.add(request) }
        catch { notificationError = error.userMessage }
    }
    /// Waits until the alert is stored, because the system may suspend the app right after a background action.
    func finishScheduling() async { await scheduling?.value }
    /// Adds 30 seconds, or starts a 30-second rest when the previous one is over.
    func extend() {
        guard holdSetID == nil, let deadline else { return }
        let extra = 30
        let remaining = max(0, Int(ceil(deadline.timeIntervalSinceNow)))
        let total = remaining > 0 ? duration + Double(extra) : Double(extra)
        startRest(seconds: remaining + extra)
        // Measure progress against the whole rest, so the ring grows by the added time instead of refilling.
        duration = total; defaults.set(total, forKey: durationKey)
    }
    func cancel() {
        deadline = nil; defaults.removeObject(forKey: key)
        holding?.cancel(); holding = nil
        hold = nil
        center.removePendingNotificationRequests(withIdentifiers: [key])
        center.removeDeliveredNotifications(withIdentifiers: [key])
    }
    /// Shows and plays an alert now, so the user can check it.
    func testAlert() async {
        notificationError = nil
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
        await refreshAlertStatus()
        let language = TrainingLanguage.current
        guard alertsEnabled else {
            notificationError = language.text("Notifications are off for this app. Turn them on in iPhone Settings.", "Այս հավելվածի ծանուցումներն անջատված են։ Միացրու դրանք iPhone-ի կարգավորումներում։")
            return
        }
        let content = UNMutableNotificationContent()
        content.title = language.text("Rest finished", "Հանգիստն ավարտված է")
        content.body = language.text("This is a test.", "Սա փորձնական ծանուցում է։")
        content.sound = WorkoutPreference.isOn(WorkoutPreference.playsSound, in: defaults) ? SoundEffect.timerDone.alert : nil
        try? await center.add(UNNotificationRequest(identifier: RestNotifications.test, content: content, trigger: nil))
    }
    func enableAlerts() {
        Task {
            do {
                if !(try await center.requestAuthorization(options: [.alert, .sound])) {
                    notificationError = TrainingLanguage.current.text("Rest alerts are disabled. You can enable them in iPhone Settings.",
                                                                      "Հանգստի ծանուցումներն անջատված են։ Կարող ես միացնել դրանք iPhone-ի կարգավորումներում։")
                }
                await refreshAlertStatus()
            } catch { notificationError = error.userMessage }
        }
    }
}

/// The rest timer floating over the workout: a full bar, or a small button while more room is needed.
struct RestTimerBar: View {
    let timer: RestTimerController
    let language: TrainingLanguage
    @Binding var isCollapsed: Bool
    @State private var isTyping = false

    var body: some View {
        ZStack(alignment: .trailing) {
            // Without a countdown there is nothing to follow while typing, and the bar would cover the set.
            if isTyping, timer.deadline == nil { EmptyView() } else if isCollapsed {
                Button { isCollapsed = false } label: { RestTimerPill(timer: timer, isLarge: true).padding(.horizontal, 14).frame(minWidth: 52, minHeight: 48).contentShape(Capsule()) }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: Capsule())
                    .accessibilityLabel(language.text("Show rest timer", "Ցուցադրել հանգստի ժամանակաչափը")).accessibilityIdentifier("show-rest-timer")
                    .transition(.scale(scale: 0.95, anchor: .trailing).combined(with: .opacity))
            } else {
                RestTimerView(timer: timer, language: language)
                    .padding(.horizontal, 12).padding(.vertical, 4).frame(maxWidth: .infinity)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24))
                    .transition(.scale(scale: 0.95, anchor: .trailing).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.horizontal).padding(.bottom, 4)
        .motion(Motion.enter, value: isCollapsed)
        .onKeyboardChange { isTyping = $0 }
    }
}

/// Timer icon, with the remaining time while a countdown runs.
struct RestTimerPill: View {
    let timer: RestTimerController
    /// Readable from where the phone lies during a set. The bar above the tabs has no room for it.
    var isLarge = false

    var body: some View {
        if let deadline = timer.deadline {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let seconds = max(0, Int(ceil(deadline.timeIntervalSince(context.date))))
                HStack(spacing: 8) {
                    CountdownRing(seconds: seconds, duration: timer.duration, side: isLarge ? 38 : 30)
                    Text(String(format: "%d:%02d", seconds / 60, seconds % 60)).font(isLarge ? .largeTitle.bold() : .headline)
                        .foregroundStyle(isLarge ? Color.countdown(seconds) : .primary).lineLimit(1).rollingNumber(Double(seconds))
                }
                .padding(.vertical, isLarge ? 8 : 0)
                .modifier(CountdownFeedback(timer: timer, seconds: seconds))
            }
        } else {
            Image(systemName: "timer").font(.title3).foregroundStyle(Color.brand)
        }
    }
}

struct RestTimerView: View {
    let timer: RestTimerController
    let language: TrainingLanguage
    /// With the space around it, a button is 44 points high. It is pressed in passing, with tired hands.
    private static let labelHeight: CGFloat = 30
    /// The phone often lies on the floor or a bench while the time runs, so it has to be read from there.
    @ScaledMetric(relativeTo: .largeTitle) private var timeSize = 50.0
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Counts taps, because a rest that starts by itself has the haptic of the logged set.
    @State private var taps = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let deadline = timer.deadline {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let seconds = max(0, Int(ceil(deadline.timeIntervalSince(context.date))))
                    countdownLayout {
                        HStack(spacing: 12) {
                            CountdownRing(seconds: seconds, duration: timer.duration, side: 50)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(timer.hold.map(holdTitle) ?? (seconds == 0 ? language.text("Rest finished", "Հանգիստն ավարտված է") : language.text("Rest", "Հանգիստ")))
                                    .font(.subheadline.weight(.semibold)).foregroundStyle(seconds == 0 ? Color.success : .secondaryText).lineLimit(1).minimumScaleFactor(0.7)
                                Text(String(format: "%d:%02d", seconds / 60, seconds % 60)).font(.system(size: min(timeSize, 72), weight: .bold))
                                    .foregroundStyle(Color.countdown(seconds)).lineLimit(1).minimumScaleFactor(0.5).rollingNumber(Double(seconds))
                                    // Digits do not use the space a line keeps for letters.
                                    .padding(.vertical, -6).accessibilityIdentifier("countdown")
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(-1)
                        HStack {
                            if timer.holdSetID == nil {
                                Button { timer.extend(); taps += 1 } label: { Text("+" + language.seconds(30)).frame(minHeight: Self.labelHeight) }.buttonStyle(.bordered)
                            } else if timer.hold?.isSwitching == false {
                                Button { timer.finishHold(); taps += 1 } label: { Text(language.text("Done", "Պատրաստ է")).frame(minHeight: Self.labelHeight) }.buttonStyle(.bordered).accessibilityIdentifier("finish-hold")
                            }
                            Button { timer.cancel(); taps += 1 } label: {
                                Label(language.text("Stop", "Կանգնեցնել"), systemImage: "xmark.circle").labelStyle(.iconOnly).font(.title3)
                                    .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    .modifier(CountdownFeedback(timer: timer, seconds: seconds))
                }
            } else {
                HStack {
                    ForEach([60, 90, 120], id: \.self) { seconds in
                        Button { timer.startRest(seconds: seconds); taps += 1 } label: { Text(language.seconds(seconds)).frame(minWidth: 40, minHeight: Self.labelHeight) }.buttonStyle(.bordered)
                    }
                    if !timer.alertsEnabled {
                        Spacer()
                        Button(action: timer.enableAlerts) {
                            Label(language.text("Enable rest alerts", "Միացնել հանգստի ծանուցումները"), systemImage: "bell.badge")
                                .labelStyle(.iconOnly).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        }
                    }
                }
            }
            if let error = timer.notificationError { Text(error).font(.caption).foregroundStyle(Color.secondaryText) }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
        .task { await timer.refreshAlertStatus() }
    }

    /// The buttons go below the time when large text leaves no room beside it.
    private var countdownLayout: AnyLayout {
        typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
    }

    private func holdTitle(_ hold: RestTimerController.Hold) -> String {
        if hold.isSwitching { return language.text("Switch sides", "Փոխիր կողմը") }
        if hold.isCardio == true { return language.text("Time", "Ժամանակ") }
        guard hold.bothSides else { return language.text("Hold", "Պահում") }
        return hold.firstSide == nil ? language.text("First side", "Առաջին կողմ") : language.text("Second side", "Երկրորդ կողմ")
    }
}

/// Counts down the last three seconds under the finger, and aloud during a hold, when nobody looks at the screen.
private struct CountdownFeedback: ViewModifier {
    let timer: RestTimerController
    let seconds: Int

    func body(content: Content) -> some View {
        content
            .sensoryFeedback(.success, trigger: seconds == 0) { _, finished in finished }
            .sensoryFeedback(trigger: seconds) { _, left in
                guard (1...3).contains(left) else { return nil }
                return timer.hold == nil ? .impact(weight: .light) : .impact
            }
            .onChange(of: seconds) { _, left in
                if timer.hold != nil, (1...3).contains(left) { SoundEffect.countdownTick.play() }
                // Otherwise the notification has the sound.
                if timer.hold == nil, left == 0, !timer.alertsEnabled { SoundEffect.timerDone.play() }
            }
    }
}

/// Drains as the countdown runs, turns orange for the last ten seconds and shows a checkmark at zero.
private struct CountdownRing: View {
    let seconds: Int
    let duration: TimeInterval
    var side = 30.0

    var body: some View {
        let line = side * 0.13
        ZStack {
            Circle().stroke(colour.opacity(0.2), lineWidth: line)
            Circle().trim(from: 0, to: duration > 0 ? min(1, Double(seconds) / duration) : 0)
                .stroke(colour, style: StrokeStyle(lineWidth: line, lineCap: .round)).rotationEffect(.degrees(-90))
                .opacity(seconds > 0 ? 1 : 0)
            Image(systemName: seconds == 0 ? "checkmark" : "timer").font(.system(size: side * 0.4, weight: .bold)).foregroundStyle(colour)
                .contentTransition(.symbolEffect(.replace))
        }
        .frame(width: side, height: side)
        .motion(.linear(duration: 1), value: seconds)
        .accessibilityHidden(true)
    }

    private var colour: Color { seconds > 10 ? .brand : .countdown(seconds) }
}

private extension Color {
    /// The time turns orange for the last ten seconds and green at the end, which is seen before the digits are read.
    static func countdown(_ seconds: Int) -> Color { seconds == 0 ? .success : seconds <= 10 ? .caution : .primary }
}
