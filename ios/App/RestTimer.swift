import SwiftUI
import TrainingCore
import UserNotifications

/// Platform notification handling stays outside workout entities and recommendation rules.
@MainActor
final class RestTimerController: ObservableObject {
    @Published private(set) var deadline: Date?
    @Published private(set) var holdSetID: UUID?
    @Published var notificationError: String?
    private let defaults: UserDefaults
    private let center: UNUserNotificationCenter
    private let key = "training.rest.deadline"
    private let holdKey = "training.rest.holdSet"
    private let sessionKey = "training.rest.session"
    init(defaults: UserDefaults = .standard, center: UNUserNotificationCenter = .current()) {
        self.defaults = defaults; self.center = center
        let stamp = defaults.double(forKey: key)
        deadline = stamp > 0 ? Date(timeIntervalSince1970: stamp) : nil
        holdSetID = defaults.string(forKey: holdKey).flatMap(UUID.init(uuidString:))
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
        deadline = end; defaults.set(end.timeIntervalSince1970, forKey: key)
        center.removePendingNotificationRequests(withIdentifiers: [key])
        Task {
            let settings = await center.notificationSettings()
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
            guard deadline == end else { return }
            let content = UNMutableNotificationContent(); content.title = title; content.sound = .default
            let request = UNNotificationRequest(identifier: key, content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: max(1, end.timeIntervalSinceNow), repeats: false))
            do { try await center.add(request) }
            catch { notificationError = error.localizedDescription }
        }
    }
    func extend(title: String) {
        guard holdSetID == nil, let deadline else { return }
        start(seconds: max(0, Int(ceil(deadline.timeIntervalSinceNow))) + 30, title: title)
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
                    notificationError = "Rest alerts are disabled. You can enable them in iPhone Settings."
                }
            } catch { notificationError = error.localizedDescription }
        }
    }
}

struct RestTimerView: View {
    @ObservedObject var timer: RestTimerController
    let language: TrainingCore.TrainingLanguage
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let deadline = timer.deadline {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let seconds = max(0, Int(ceil(deadline.timeIntervalSince(context.date))))
                    HStack {
                        Label(timer.holdSetID != nil ? (seconds == 0 ? language.text("Hold finished", "Պահումն ավարտված է") : language.text("Hold", "Պահում")) : (seconds == 0 ? language.text("Rest finished", "Հանգիստն ավարտված է") : language.text("Rest", "Հանգիստ")), systemImage: "timer")
                        Spacer()
                        Text(String(format: "%d:%02d", seconds / 60, seconds % 60)).monospacedDigit()
                        if timer.holdSetID == nil {
                            Button("+30 s") { timer.extend(title: language.text("Rest finished", "Հանգիստն ավարտված է")) }.buttonStyle(.bordered)
                        }
                        Button(language.text("Stop", "Կանգնեցնել"), systemImage: "xmark.circle", action: timer.cancel).labelStyle(.iconOnly)
                    }
                    .sensoryFeedback(.success, trigger: seconds == 0) { _, finished in finished }
                }
            } else {
                HStack {
                    ForEach([60, 90, 120], id: \.self) { seconds in
                        Button("\(seconds) s") { timer.start(seconds: seconds, title: language.text("Rest finished", "Հանգիստն ավարտված է")) }.buttonStyle(.bordered)
                    }
                }
            }
            Button(action: timer.enableAlerts) {
                Text(language.text("Enable rest alerts", "Միացնել հանգստի ծանուցումները")).font(.subheadline)
                    .frame(minHeight: 44).contentShape(Rectangle())
            }
            if let error = timer.notificationError { Text(error).font(.caption).foregroundStyle(Color.secondaryText) }
        }
    }
}
