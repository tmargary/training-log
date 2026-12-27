import SwiftUI
import TrainingCore

/// What a workout is for: everything, the upper or lower body, or the groups tapped on the figure, to train or to stretch.
struct SessionFocusPicker: View {
    @Binding var focus: WorkoutFocus
    let language: TrainingLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(language.text("What to train?", "Ի՞նչ մարզել")).font(.headline)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { presets }.fixedSize()
                Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                    GridRow { preset(.full); preset(.upper) }
                    GridRow { preset(.lower); preset(.stretching) }
                }
            }
            MuscleGroupPicker(chosen: focus.groups, language: language, hint: hint, identifier: "chosen-focus") { group in
                focus.groups = TrainingPreferences.Priority.allCases.filter { $0 == group ? !focus.groups.contains($0) : focus.groups.contains($0) }
            }
            if focus.isStretching {
                Text(language.text("Not counted as a workout of the week.", "Չի հաշվվում որպես շաբաթվա մարզում։"))
                    .font(.caption).foregroundStyle(Color.secondaryText).multilineTextAlignment(.center).frame(maxWidth: .infinity)
            }
        }
        .motion(Motion.enter, value: focus.isStretching)
    }

    private var hint: String {
        focus.isStretching ? language.text("Tap muscles to stretch only those.", "Հպիր մկաններին՝ միայն դրանք ձգելու համար։")
            : language.text("Tap muscles to train only those.", "Հպիր մկաններին՝ միայն դրանք մարզելու համար։")
    }

    private enum Preset: String, CaseIterable {
        case full, upper, lower, stretching

        var focus: WorkoutFocus {
            switch self {
            case .full: WorkoutFocus()
            case .upper: WorkoutFocus(groups: TrainingPreferences.Priority.upperBody)
            case .lower: WorkoutFocus(groups: TrainingPreferences.Priority.lowerBody)
            case .stretching: WorkoutFocus(isStretching: true)
            }
        }
    }

    private var presets: some View { ForEach(Preset.allCases, id: \.self) { preset($0) } }

    private func preset(_ preset: Preset) -> some View {
        let title = switch preset {
        case .full: language.text("Full body", "Ամբողջ մարմին")
        case .upper: language.text("Upper", "Վերին")
        case .lower: language.text("Lower", "Ստորին")
        case .stretching: language.text("Stretching", "Ձգումներ")
        }
        // Muscles chosen on the figure narrow a stretching session down. It stays one.
        let isSelected = preset == .stretching ? focus.isStretching : focus == preset.focus
        return ChoiceChip(title: title, isSelected: isSelected, fills: true) { focus = preset.focus }.accessibilityIdentifier("focus-\(preset.rawValue)")
    }
}

/// The length of a workout, as a row to slide through.
struct MinutesPicker: View {
    @Binding var minutes: Int
    var isStretching = false
    let language: TrainingLanguage

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(choices, id: \.self) { choice in
                        ChoiceChip(title: language.minutes(choice), isSelected: minutes == choice) { minutes = choice }
                    }
                }
            }
            .scrollIndicators(.hidden)
            .onAppear { scroll.scrollTo(minutes, anchor: .center) }
            .onChange(of: isStretching) { scroll.scrollTo(minutes, anchor: .center) }
        }
    }

    private var choices: [Int] {
        isStretching ? Set(Stretching.minuteChoices + [minutes]).sorted() : TrainingPreferences.minuteChoices(including: minutes)
    }
}
