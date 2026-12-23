import SwiftUI
import TrainingCore

/// Ways to begin on the Today screen: the suggested workout, the last one again, or an empty one.
struct StartWorkoutCard: View {
    let store: WorkoutStore
    let model: PlanningViewModel
    let language: TrainingLanguage
    /// Starts an empty workout or opens the one that was just started.
    let open: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let plan = model.plan, !plan.items.isEmpty {
                suggestion(plan)
                Button { start { store.start(plan) } } label: {
                    WideButtonLabel(title: language.text("Start workout", "Սկսել մարզումը"), systemImage: "play.fill")
                }
                .buttonStyle(.glassProminent).tint(.prominentFill).disabled(model.isUpdating).accessibilityIdentifier("start-suggested-workout")
            } else {
                Text(language.text("Ready to train?", "Պատրա՞ստ ես մարզվել")).font(.largeTitle.bold())
                NavigationLink { PlanningView(store: store, model: model, language: language, started: open) } label: {
                    WideButtonLabel(title: language.text("Plan a workout", "Պլանավորել մարզում"), systemImage: "sparkles")
                }.buttonStyle(.glassProminent).tint(.prominentFill).accessibilityIdentifier("suggest-workout")
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { alternatives }
                VStack(spacing: 10) { alternatives }
            }
        }
        .motion(Motion.enter, value: model.plan?.items.map(\.id))
        .refreshesPlan(model, store: store)
    }

    private func suggestion(_ plan: WorkoutPlan) -> some View {
        let overview = store.focus(of: plan)
        return NavigationLink { PlanningView(store: store, model: model, language: language, started: open) } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label(language.text("Suggested for today", "Այսօրվա առաջարկը"), systemImage: "sparkles").font(.headline).foregroundStyle(Color.brand)
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Color.secondaryText).accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(overview.title(language)).font(.largeTitle.bold()).foregroundStyle(Color.primary)
                    if let focus = overview.focus(language) { Text(focus).foregroundStyle(Color.primary) }
                    PlanFacts(plan: plan, language: language)
                }.multilineTextAlignment(.leading)
                HStack(spacing: -10) {
                    ForEach(plan.items.prefix(Self.pictures)) { item in
                        ExerciseThumbnail(name: store.profiles[item.id]?.frames.first, side: 52)
                            .background(Color.cardSurface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                            .overlay { RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(Color.cardSurface, lineWidth: 2) }
                    }
                    if plan.items.count > Self.pictures {
                        Text("+\(plan.items.count - Self.pictures)").font(.subheadline.bold()).foregroundStyle(Color.secondaryText).padding(.leading, 18)
                    }
                }.accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(language.text("Shows and adjusts the plan", "Ցուցադրում և փոխում է պլանը"))
        .accessibilityIdentifier("suggest-workout")
    }

    private static let pictures = 6

    @ViewBuilder
    private var alternatives: some View {
        if let last = store.completed.first(where: { !$0.trainedExercises.isEmpty }) {
            alternative(language.text("Repeat last", "Կրկնել վերջինը"), systemImage: "arrow.counterclockwise") { start { store.startRepeating(last) } }
                .accessibilityIdentifier("repeat-workout")
        }
        alternative(language.text("Empty workout", "Դատարկ մարզում"), systemImage: "plus", action: open).accessibilityIdentifier("start-workout")
    }

    private func alternative(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage).font(.subheadline.weight(.semibold)).lineLimit(1).frame(maxWidth: .infinity).padding(.vertical, 6)
        }.buttonStyle(.glass)
    }

    private func start(_ begin: () -> Bool) { if begin() { open() } }
}
