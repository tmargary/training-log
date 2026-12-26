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
            MuscleGroupPicker(chosen: chosen, language: language, identifier: "chosen-focus") { group in
                model.focus = TrainingPreferences.Priority.allCases.filter { $0 == group ? !chosen.contains($0) : chosen.contains($0) }
            }
        }
    }

    private func preset(_ title: String, _ groups: [TrainingPreferences.Priority], id: String) -> some View {
        ChoiceChip(title: title, isSelected: chosen == groups, fills: true) { model.focus = groups }.accessibilityIdentifier(id)
    }
}
