import SwiftUI
import TrainingCore

/// The body to tap for a muscle.
struct MusclePicker: View {
    @Binding var muscle: String?
    /// Muscles of the exercise that is being replaced.
    var trained: [String: Double] = [:]
    let language: TrainingLanguage

    var body: some View {
        VStack(spacing: 10) {
            MuscleFigures(values: muscle.map { trained.merging([$0: 2]) { $1 } } ?? trained, target: 2, language: language, selected: muscle) { tapped in
                muscle = muscle == tapped ? nil : tapped
            }
            .frame(maxWidth: .infinity, maxHeight: 210)
            if let muscle {
                Button { self.muscle = nil } label: { Label(MuscleNames.name(muscle, language), systemImage: "xmark").font(.subheadline.weight(.semibold)) }
                    .buttonStyle(.bordered).buttonBorderShape(.capsule).frame(minHeight: 44)
                    .accessibilityHint(language.text("Shows all muscles", "Ցուցադրում է բոլոր մկանները")).accessibilityIdentifier("chosen-muscle")
            } else { MuscleHint(language: language) }
        }
        .padding(.vertical, 4)
        .motion(Motion.enter, value: muscle)
        .sensoryFeedback(.selection, trigger: muscle)
    }
}
