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
    private(set) var holdSetID: UUID?
    var notificationError: String?
    private(set) var alertsEnabled = false
    private let defaults: UserDefaults
    private let center: UNUserNotificationCenter
    private let key = "training.rest.deadline"
    private let durationKey = "training.rest.duration"
    private let holdKey = "training.rest.holdSet"
    private let sessionKey = "training.rest.session"
    init(defaults: UserDefaults = .standard, center: UNUserNotificationCenter = .current()) {
        self.defaults = defaults; self.center = center
        let stamp = defaults.double(forKey: key)
        deadline = stamp > 0 ? Date(timeIntervalSince1970: stamp) : nil
        duration = defaults.double(forKey: durationKey)
        holdSetID = defaults.string(forKey: holdKey).flatMap(UUID.init(uuidString:))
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
    }
    func start(seconds: Int, title: String, holdSetID: UUID? = nil) {
        let end = Date().addingTimeInterval(Double(seconds))
        self.holdSetID = holdSetID
        defaults.set(holdSetID?.uuidString, forKey: holdKey)
        duration = Double(seconds); defaults.set(duration, forKey: durationKey)
        deadline = end; defaults.set(end.timeIntervalSince1970, forKey: key)
        center.removePendingNotificationRequests(withIdentifiers: [key])
        Task {
            let settings = await center.notificationSettings()
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
            guard deadline == end else { return }
            let content = UNMutableNotificationContent(); content.title = title; content.sound = .default
            let request = UNNotificationRequest(identifier: key, content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: max(1, end.timeIntervalSinceNow), repeats: false))
            do { try await center.add(request) }
            catch { notificationError = error.userMessage }
        }
    }
    func extend(title: String) {
        guard holdSetID == nil, let deadline else { return }
        let extra = 30
        let total = duration + Double(extra)
        start(seconds: max(0, Int(ceil(deadline.timeIntervalSinceNow))) + extra, title: title)
        // Measure progress against the whole rest, so the ring grows by the added time instead of refilling.
        duration = total; defaults.set(total, forKey: durationKey)
    }
    func cancel() {
        deadline = nil; defaults.removeObject(forKey: key)
        holdSetID = nil; defaults.removeObject(forKey: holdKey)
        center.removePendingNotificationRequests(withIdentifiers: [key])
        center.removeDeliveredNotifications(withIdentifiers: [key])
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

    var body: some View {
        ZStack(alignment: .trailing) {
            if isCollapsed {
                Button { isCollapsed = false } label: { RestTimerPill(timer: timer).padding(.horizontal, 14).frame(minWidth: 52, minHeight: 48).contentShape(Capsule()) }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: Capsule())
                    .accessibilityLabel(language.text("Show rest timer", "Ցուցադրել հանգստի ժամանակաչափը")).accessibilityIdentifier("show-rest-timer")
                    .transition(.scale(scale: 0.95, anchor: .trailing).combined(with: .opacity))
            } else {
                RestTimerView(timer: timer, language: language)
                    .padding(.horizontal, 12).padding(.vertical, 6).frame(maxWidth: .infinity)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24))
                    .transition(.scale(scale: 0.95, anchor: .trailing).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.horizontal).padding(.bottom, 4)
        .motion(Motion.enter, value: isCollapsed)
    }
}

/// Timer icon, with the remaining time while a countdown runs.
private struct RestTimerPill: View {
    let timer: RestTimerController

    var body: some View {
        if let deadline = timer.deadline {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let seconds = max(0, Int(ceil(deadline.timeIntervalSince(context.date))))
                HStack(spacing: 8) {
                    CountdownRing(seconds: seconds, duration: timer.duration)
                    Text(String(format: "%d:%02d", seconds / 60, seconds % 60)).font(.headline).monospacedDigit()
                }
                .sensoryFeedback(.success, trigger: seconds == 0) { _, finished in finished }
            }
        } else {
            Image(systemName: "timer").font(.title3).foregroundStyle(Color.brand)
        }
    }
}

struct RestTimerView: View {
    let timer: RestTimerController
    let language: TrainingLanguage
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let deadline = timer.deadline {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let seconds = max(0, Int(ceil(deadline.timeIntervalSince(context.date))))
                    HStack {
                        CountdownRing(seconds: seconds, duration: timer.duration)
                        Text(timer.holdSetID != nil ? (seconds == 0 ? language.text("Hold finished", "Պահումն ավարտված է") : language.text("Hold", "Պահում")) : (seconds == 0 ? language.text("Rest finished", "Հանգիստն ավարտված է") : language.text("Rest", "Հանգիստ")))
                            .font(.headline).foregroundStyle(seconds == 0 ? Color.success : .primary)
                        Spacer()
                        Text(String(format: "%d:%02d", seconds / 60, seconds % 60)).font(.title3.bold()).rollingNumber(Double(seconds))
                        if timer.holdSetID == nil {
                            Button("+" + language.seconds(30)) { timer.extend(title: language.text("Rest finished", "Հանգիստն ավարտված է")) }.buttonStyle(.bordered)
                        }
                        Button(language.text("Stop", "Կանգնեցնել"), systemImage: "xmark.circle", action: timer.cancel).labelStyle(.iconOnly)
                    }
                    .sensoryFeedback(.success, trigger: seconds == 0) { _, finished in finished }
                }
            } else {
                HStack {
                    ForEach([60, 90, 120], id: \.self) { seconds in
                        Button(language.seconds(seconds)) { timer.start(seconds: seconds, title: language.text("Rest finished", "Հանգիստն ավարտված է")) }.buttonStyle(.bordered)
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
        .task { await timer.refreshAlertStatus() }
    }
}

/// Drains as the countdown runs, turns orange for the last ten seconds and shows a checkmark at zero.
private struct CountdownRing: View {
    let seconds: Int
    let duration: TimeInterval

    var body: some View {
        ZStack {
            Circle().stroke(colour.opacity(0.2), lineWidth: 4)
            Circle().trim(from: 0, to: duration > 0 ? min(1, Double(seconds) / duration) : 0)
                .stroke(colour, style: StrokeStyle(lineWidth: 4, lineCap: .round)).rotationEffect(.degrees(-90))
                .opacity(seconds > 0 ? 1 : 0)
            Image(systemName: seconds == 0 ? "checkmark" : "timer").font(.caption.bold()).foregroundStyle(colour)
                .contentTransition(.symbolEffect(.replace))
        }
        .frame(width: 30, height: 30)
        .motion(.linear(duration: 1), value: seconds)
        .accessibilityHidden(true)
    }

    private var colour: Color { seconds == 0 ? .success : seconds <= 10 ? .caution : .brand }
}
