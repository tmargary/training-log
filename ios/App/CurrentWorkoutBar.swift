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
        .fitsBar()
        .accessibilityElement(children: .combine)
        .accessibilityHint(language.text("Returns to the workout", "Վերադառնում է մարզմանը"))
        .accessibilityIdentifier("current-workout")
    }
}

private extension View {
    /// The system gives the bar one fixed height. Its text stops growing before it is cut off, and holding the bar shows it large, like tab bar items.
    func fitsBar() -> some View { dynamicTypeSize(...DynamicTypeSize.xLarge).accessibilityShowsLargeContentViewer() }
}

/// The button that starts the plan, floating over the end of its page.
private struct PlanStartModifier: ViewModifier {
    let model: PlanningViewModel
    let isAvailable: Bool
    let language: TrainingLanguage
    let start: (WorkoutPlan) -> Void

    func body(content: Content) -> some View {
        let plan = isAvailable ? model.startablePlan : nil
        // Part of the page, so it comes and goes with it. The bar above the tab bar would appear and vanish at once.
        content.safeAreaBar(edge: .bottom) {
            ZStack {
                if let plan {
                    Button { start(plan) } label: {
                        Label(language.text("Start · ", "Սկսել · ") + language.minutes(plan.minutes), systemImage: "play.fill")
                            .font(.headline).lineLimit(1).minimumScaleFactor(0.7).rollingNumber(Double(plan.minutes))
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.punch).disabled(model.isUpdating)
                    .accessibilityIdentifier("start-suggested-workout")
                    .padding(.horizontal, 16).padding(.bottom, 8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }.motion(Motion.value, value: plan == nil)
        }
    }
}

extension View {
    /// Shows a button that starts the plan above the tab bar.
    func startsPlan(_ model: PlanningViewModel, isAvailable: Bool, language: TrainingLanguage, start: @escaping (WorkoutPlan) -> Void) -> some View {
        modifier(PlanStartModifier(model: model, isAvailable: isAvailable, language: language, start: start))
    }

    /// Adds the running workout above the tab bar.
    @ViewBuilder
    func workoutBar(_ session: WorkoutSession?, model: WorkoutSessionModel, language: TrainingLanguage, open: @escaping () -> Void) -> some View {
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
                .rollingNumber(Double(seconds))
        }
    }
}
