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

/// The plan on screen, which the bar above the tab bar offers to start.
@MainActor
@Observable
final class PlanOffer {
    fileprivate var model: PlanningViewModel?
    fileprivate var start: (WorkoutPlan) -> Void = { _ in }
    fileprivate var plan: WorkoutPlan? { model?.startablePlan }
}

private struct StartPlanBar: View {
    let plan: WorkoutPlan
    let offer: PlanOffer
    let language: TrainingLanguage

    var body: some View {
        Button { offer.start(plan) } label: {
            StartPlanLabel(plan: plan, language: language)
                .lineLimit(1).minimumScaleFactor(0.7)
                .padding(.horizontal, 18)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .foregroundStyle(.white)
                .background(Color.prominentFill, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(PunchButtonStyle(isFilled: false))
        .fitsBar()
        .disabled(offer.model?.isUpdating ?? true)
        .accessibilityIdentifier("start-suggested-workout")
    }
}

private struct StartPlanLabel: View {
    let plan: WorkoutPlan
    let language: TrainingLanguage

    var body: some View {
        Label(language.text("Start · ", "Սկսել · ") + language.minutes(plan.minutes), systemImage: "play.fill").font(.headline)
    }
}

/// Offers the plan while its page is on screen.
private struct PlanStartModifier: ViewModifier {
    let model: PlanningViewModel
    let language: TrainingLanguage
    let start: (WorkoutPlan) -> Void
    @Environment(PlanOffer.self) private var offer

    func body(content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content
                .onAppear { offer.start = start; offer.model = model }
                .onDisappear { offer.model = nil }
        } else {
            // Adding the shared bar there rebuilds the tabs, which would close the page.
            content.safeAreaBar(edge: .bottom) {
                if let plan = model.startablePlan {
                    Button { start(plan) } label: { StartPlanLabel(plan: plan, language: language).frame(maxWidth: .infinity).padding(.vertical, 8) }
                        .buttonStyle(.glassProminent).tint(.prominentFill).disabled(model.isUpdating)
                        .accessibilityIdentifier("start-suggested-workout")
                        .padding(.horizontal, 16).padding(.bottom, 8)
                }
            }
        }
    }
}

extension View {
    /// Shows a button that starts the plan above the tab bar. It moves beside the tab bar when that shrinks.
    func startsPlan(_ model: PlanningViewModel, language: TrainingLanguage, start: @escaping (WorkoutPlan) -> Void) -> some View {
        modifier(PlanStartModifier(model: model, language: language, start: start))
    }

    /// Adds the running workout above the tab bar, or else the plan on screen.
    @ViewBuilder
    func workoutBar(_ session: WorkoutSession?, offer: PlanOffer, model: WorkoutSessionModel, language: TrainingLanguage, open: @escaping () -> Void) -> some View {
        if #available(iOS 26.1, *) {
            tabViewBottomAccessory(isEnabled: session != nil || offer.plan != nil) {
                if let session { CurrentWorkoutBar(session: session, model: model, language: language, open: open) }
                else if let plan = offer.plan { StartPlanBar(plan: plan, offer: offer, language: language) }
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
