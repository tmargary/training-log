import SwiftUI
import TrainingCore

/// The ways the body is used on a screen. `MuscleFigures` draws it; screens use one of these views, so that size,
/// colours, names and feedback are the same everywhere.

/// The body to tap. It has to stay under the finger, so its height is fixed, and a screen puts whatever a choice shows or
/// hides below it, never above. In a row of a list, the row also needs `growsDownward`.
struct BodyPicker<Choice: Equatable>: View {
    /// What the taps change. A tap is felt when it does.
    let choice: Choice
    let values: [String: Double]
    var target: Double = 1
    var selected: Set<String> = []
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
    /// Shown while nothing is chosen.
    let hint: String
    /// Names the line of chosen groups for UI tests.
    let identifier: String
    let toggle: (TrainingPreferences.Priority) -> Void

    var body: some View {
        VStack(spacing: 8) {
            BodyPicker(choice: chosen, values: .marked(chosen.flatMap(\.regions)), language: language) { muscle in
                if let group = TrainingPreferences.Priority(tapped: muscle) { toggle(group) }
            }
            BodyCaption(names: chosen.map { $0.title(language) }, hint: hint, identifier: identifier)
        }
    }
}

/// The line below a body: what is chosen on it, or a hint. It is always there, so the first choice moves nothing.
struct BodyCaption: View {
    let names: [String]
    let hint: String
    let identifier: String

    var body: some View {
        ZStack {
            if names.isEmpty { Text(hint).foregroundStyle(Color.secondaryText) }
            else { Text(names.joined(separator: ", ")).fontWeight(.semibold).accessibilityIdentifier(identifier) }
        }
        .font(.subheadline).multilineTextAlignment(.center).frame(maxWidth: .infinity)
    }
}

extension View {
    /// For the content of a list row that changes its height. While the row resizes, the list would centre the content in it,
    /// so everything would jump by half the difference and slide back. This keeps the top in place.
    func growsDownward() -> some View { frame(minHeight: 0, maxHeight: .infinity, alignment: .top) }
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
