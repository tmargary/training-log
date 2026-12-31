import SwiftUI
import TrainingCore
import UIKit

/// Says what became of the workout on the Lock Screen, and how to bring it back. Left out while the status is idle.
@MainActor
struct LiveActivityStatusRow: View {
    let model: WorkoutSessionModel
    let language: TrainingLanguage
    @Environment(\.openURL) private var openURL

    var body: some View {
        switch model.activity.status {
        case .idle:
            EmptyView()
        case .shown:
            row(language.text("It is on for this workout. If you don't see it on the Lock Screen, restart your iPhone.",
                              "Միացված է այս մարզման համար։ Եթե կողպէկրանին չի երևում, վերագործարկիր iPhone-ը։"))
        case .off:
            row(language.text("Live Activities are off for Amoor in iPhone Settings.", "Live Activities-ն անջատված է Amoor-ի համար iPhone-ի կարգավորումներում։"),
                action: language.text("Open iPhone Settings", "Բացել iPhone-ի կարգավորումները")) {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        case .removed:
            row(language.text("You removed it during this workout.", "Դու հեռացրել ես այն այս մարզման ընթացքում։"), action: language.text("Show again", "Կրկին ցուցադրել"), perform: showAgain)
        case .failed(let reason):
            row(language.text("The iPhone didn't show it: ", "iPhone-ը չցուցադրեց այն՝ ") + reason, action: language.text("Try again", "Կրկին փորձել"), perform: showAgain)
        }
    }

    private func row(_ text: String, action: String? = nil, perform: @escaping () -> Void = {}) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text).font(.footnote).foregroundStyle(Color.secondaryText).accessibilityIdentifier("live-activity-status")
            if let action {
                Button(action, action: perform).buttonStyle(.borderless).font(.subheadline.weight(.semibold)).frame(minHeight: 44).accessibilityIdentifier("live-activity-fix")
            }
        }
    }

    private func showAgain() {
        model.activity.forgetRemoval()
        Task { await model.syncActivity() }
    }
}
