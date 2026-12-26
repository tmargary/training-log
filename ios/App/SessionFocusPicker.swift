import SwiftUI
import TrainingCore

/// What to train today: everything, the upper or lower body, or the groups tapped on the figure.
struct SessionFocusPicker: View {
    @Bindable var model: PlanningViewModel
    let language: TrainingLanguage

    private static let upper: [TrainingPreferences.Priority] = [.chest, .back, .shoulders, .arms]
    private static let lower: [TrainingPreferences.Priority] = [.glutes, .legs, .calves]
    private var chosen: [TrainingPreferences.Priority] { model.focus }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(language.text("What to train?", "Ի՞նչ մարզել")).font(.headline)
            HStack(spacing: 8) {
                preset(language.text("Full body", "Ամբողջ մարմին"), [], id: "focus-full")
                preset(language.text("Upper", "Վերին"), Self.upper, id: "focus-upper")
                preset(language.text("Lower", "Ստորին"), Self.lower, id: "focus-lower")
            }
            MuscleFigures(values: Dictionary(chosen.flatMap(\.regions).map { ($0, 1.0) }) { first, _ in first }, target: 1, language: language) { muscle in
                guard let group = TrainingPreferences.Priority(tapped: muscle) else { return }
                model.focus = TrainingPreferences.Priority.allCases.filter { $0 == group ? !chosen.contains($0) : chosen.contains($0) }
            }
            .frame(maxWidth: .infinity).frame(height: 230)
            if !chosen.isEmpty {
                Text(chosen.map { $0.title(language) }.joined(separator: ", ")).font(.subheadline.weight(.semibold)).accessibilityIdentifier("chosen-focus")
            }
        }
        .sensoryFeedback(.selection, trigger: chosen)
    }

    private func preset(_ title: String, _ groups: [TrainingPreferences.Priority], id: String) -> some View {
        ChoiceChip(title: title, isSelected: chosen == groups, fills: true) { model.focus = groups }.accessibilityIdentifier(id)
    }
}
