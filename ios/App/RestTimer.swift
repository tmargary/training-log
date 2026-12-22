import SwiftUI
import TrainingCore
import UserNotifications

/// Platform notification handling stays outside workout entities and recommendation rules.
@MainActor
final class RestTimerController: ObservableObject {
    @Published private(set) var deadline: Date?
    @Published var notificationError: String?
    private let defaults: UserDefaults
    private let center: UNUserNotificationCenter
    private let key = "training.rest.deadline"
    init(defaults: UserDefaults = .standard, center: UNUserNotificationCenter = .current()) {
        self.defaults = defaults; self.center = center
        let stamp = defaults.double(forKey: key)
        deadline = stamp > 0 ? Date(timeIntervalSince1970: stamp) : nil
    }
    func start(seconds: Int, title: String) {
        let end = Date().addingTimeInterval(Double(seconds))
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
    func cancel() {
        deadline = nil; defaults.removeObject(forKey: key)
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
                        Label(seconds == 0 ? language.text("Rest finished", "Հանգիստն ավարտված է") : language.text("Rest", "Հանգիստ"), systemImage: "timer")
                        Spacer()
                        Text(String(format: "%d:%02d", seconds / 60, seconds % 60)).monospacedDigit()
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
            Button(language.text("Enable rest alerts", "Միացնել հանգստի ծանուցումները"), action: timer.enableAlerts).font(.caption)
            if let error = timer.notificationError { Text(error).font(.caption).foregroundStyle(.secondary) }
        }
    }
}
