import SwiftUI
import TrainingCore

/// What a workout trains: everything, the upper or lower body, or the groups tapped on the figure.
struct SessionFocusPicker: View {
    @Binding var chosen: [TrainingPreferences.Priority]
    let language: TrainingLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(language.text("What to train?", "Ի՞նչ մարզել")).font(.headline)
            HStack(spacing: 8) {
                preset(language.text("Full body", "Ամբողջ մարմին"), [], id: "focus-full")
                preset(language.text("Upper", "Վերին"), TrainingPreferences.Priority.upperBody, id: "focus-upper")
                preset(language.text("Lower", "Ստորին"), TrainingPreferences.Priority.lowerBody, id: "focus-lower")
            }
            MuscleGroupPicker(chosen: chosen, language: language, identifier: "chosen-focus") { group in
                chosen = TrainingPreferences.Priority.allCases.filter { $0 == group ? !chosen.contains($0) : chosen.contains($0) }
            }
        }
    }

    private func preset(_ title: String, _ groups: [TrainingPreferences.Priority], id: String) -> some View {
        ChoiceChip(title: title, isSelected: chosen == groups, fills: true) { chosen = groups }.accessibilityIdentifier(id)
    }
}

/// The length of a workout, as a row to slide through.
struct MinutesPicker: View {
    @Binding var minutes: Int
    let language: TrainingLanguage

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(TrainingPreferences.minuteChoices(including: minutes), id: \.self) { choice in
                        ChoiceChip(title: language.minutes(choice), isSelected: minutes == choice) { minutes = choice }
                    }
                }
            }
            .scrollIndicators(.hidden)
            .onAppear { scroll.scrollTo(minutes, anchor: .center) }
        }
    }
}
