import SwiftUI
import TrainingCore

/// The running workout, shown above the tab bar on every tab. Tapping it returns to the workout.
private struct CurrentWorkoutBar: View {
    let session: WorkoutSession
    let model: WorkoutSessionModel
    let language: TrainingLanguage
    let open: () -> Void

    var body: some View {
        let next = model.nextSet
        Button(action: open) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(next?.exercise.definition.name(language) ?? language.text("Workout in progress", "Ընթացիկ մարզում")).font(.subheadline.weight(.semibold))
                    Text(next?.detail(language) ?? "\(session.loggedSets)/\(session.totalSets) \(language.text("sets", "մոտեցում"))")
                        .font(.caption).foregroundStyle(Color.secondaryText)
                }.lineLimit(1)
                Spacer(minLength: 8)
                if model.timer.deadline != nil { RestTimerPill(timer: model.timer) } else { WorkoutClock(start: session.startedAt).font(.headline) }
                Image(systemName: "chevron.up").font(.footnote.bold()).foregroundStyle(Color.brand).accessibilityHidden(true)
            }
            .padding(.horizontal, 18)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(language.text("Returns to the workout", "Վերադառնում է մարզմանը"))
        .accessibilityIdentifier("current-workout")
    }
}

extension View {
    /// Adds the running workout above the tab bar while there is one.
    @ViewBuilder
    func currentWorkoutBar(_ session: WorkoutSession?, model: WorkoutSessionModel, language: TrainingLanguage, open: @escaping () -> Void) -> some View {
        if #available(iOS 26.1, *) {
            tabViewBottomAccessory(isEnabled: session != nil) {
                if let session { CurrentWorkoutBar(session: session, model: model, language: language, open: open) }
            }
        } else if let session {
            tabViewBottomAccessory { CurrentWorkoutBar(session: session, model: model, language: language, open: open) }
        } else { self }
    }
}

/// Time since the workout started, updated every second.
struct WorkoutClock: View {
    let start: Date

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let seconds = max(0, Int(context.date.timeIntervalSince(start)))
            Text(seconds < 3600 ? String(format: "%d:%02d", seconds / 60, seconds % 60) : String(format: "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60))
                .monospacedDigit()
        }
    }
}
