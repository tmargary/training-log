import SwiftUI
import TrainingCore

/// The ways the body is used on a screen. `MuscleFigures` draws it; screens use one of these views, so that size,
/// colours, names and feedback are the same everywhere.

/// The body to tap. Its height is fixed, so that it keeps its size when what stands around it changes.
struct BodyPicker<Choice: Equatable>: View {
    /// What the taps change. A tap is felt when it does.
    let choice: Choice
    let values: [String: Double]
    var target: Double = 1
    var selected: String? = nil
    var height: CGFloat = 230
    let language: TrainingLanguage
    let select: (String) -> Void

    var body: some View {
        MuscleFigures(values: values, target: target, language: language, selected: selected, select: select)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .sensoryFeedback(.selection, trigger: choice)
    }
}

/// Muscle groups chosen on the body, with their names below.
struct MuscleGroupPicker: View {
    let chosen: [TrainingPreferences.Priority]
    let language: TrainingLanguage
    /// Names the line of chosen groups for UI tests.
    let identifier: String
    let toggle: (TrainingPreferences.Priority) -> Void

    var body: some View {
        VStack(spacing: 8) {
            BodyPicker(choice: chosen, values: .marked(chosen.flatMap(\.regions)), language: language) { muscle in
                if let group = TrainingPreferences.Priority(tapped: muscle) { toggle(group) }
            }
            if !chosen.isEmpty {
                Text(chosen.map { $0.title(language) }.joined(separator: ", "))
                    .font(.subheadline.weight(.semibold)).accessibilityIdentifier(identifier)
            }
        }
    }
}

/// The body beside a title, showing what a workout or an exercise trains.
struct BodyThumbnail: View {
    let roles: [String: Double]
    let width: CGFloat
    let language: TrainingLanguage

    var body: some View {
        MuscleFigures(values: roles, target: 2, language: language, isLabelled: false).frame(width: width)
    }
}

extension Dictionary where Key == String, Value == Double {
    /// The same value for each of the muscles.
    static func marked(_ muscles: [String], _ value: Double = 1) -> Self {
        Self(muscles.map { ($0, value) }) { first, _ in first }
    }
}
