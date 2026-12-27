import TrainingCore
import UserNotifications

/// Rest alerts with buttons that work without opening the app.
@MainActor
final class RestNotifications: NSObject, UNUserNotificationCenterDelegate {
    static let shared = RestNotifications()
    nonisolated static let setKey = "setID"
    nonisolated static let holdKey = "hold"
    /// Alerts for a set whose values are known can log it directly.
    nonisolated static let loggable = "rest.loggable"
    nonisolated static let plain = "rest.plain"
    nonisolated static let test = "rest.test"
    private enum Action { static let log = "log", extend = "extend" }

    func register(language: TrainingLanguage = .current) {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let log = UNNotificationAction(identifier: Action.log, title: language.text("Log set", "Գրանցել մոտեցումը"), icon: UNNotificationActionIcon(systemImageName: "checkmark"))
        let extend = UNNotificationAction(identifier: Action.extend, title: "+" + language.seconds(30), icon: UNNotificationActionIcon(systemImageName: "timer"))
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.loggable, actions: [log, extend], intentIdentifiers: []),
            UNNotificationCategory(identifier: Self.plain, actions: [extend], intentIdentifiers: [])
        ])
    }

    /// The timer is already on screen while the app is open, so only the sound is needed.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        if notification.request.content.userInfo[Self.holdKey] != nil { return completionHandler([]) }
        completionHandler(notification.request.identifier == Self.test ? [.banner, .sound] : [.sound])
    }

    /// UIKit requires the completion call on the main thread. The `async` form of this method makes it on another one and crashes.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                            withCompletionHandler completionHandler: @escaping @Sendable () -> Void) {
        let action = response.actionIdentifier
        let setID = response.notification.request.content.userInfo[Self.setKey] as? String
        Task { @MainActor in
            await handle(action, setID: setID)
            completionHandler()
        }
    }

    private func handle(_ action: String, setID: String?) async {
        let model = WorkoutSessionModel.shared
        switch action {
        case Action.log:
            guard let setID else { return }
            do { try await model.logSet(id: setID) } catch { model.store?.errorMessage = error.userMessage }
        case Action.extend: await model.extendRest()
        case UNNotificationDefaultActionIdentifier: model.request = .show
        default: break
        }
    }
}
