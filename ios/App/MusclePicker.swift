import SwiftUI
import TrainingCore

/// The body to tap for muscles, as many as wanted. A second tap takes one back.
struct MusclePicker: View {
    @Binding var muscles: [String]
    /// Muscles of the exercise that is being replaced.
    var trained: [String: Double] = [:]
    let language: TrainingLanguage

    private var names: String { muscles.map { MuscleNames.name($0, language) }.joined(separator: ", ") }

    var body: some View {
        VStack(spacing: 10) {
            BodyPicker(choice: muscles, values: trained.merging([String: Double].marked(muscles, 2)) { $1 }, target: 2, selected: Set(muscles), height: 210, language: language) { tapped in
                if muscles.contains(tapped) { muscles.removeAll { $0 == tapped } } else { muscles.append(tapped) }
            }
            if muscles.isEmpty {
                Text(language.text("Tap the muscles you want to train.", "Հպիր այն մկաններին, որոնք ուզում ես մարզել։"))
                    .font(.caption).foregroundStyle(Color.secondaryText).frame(minHeight: 44)
            } else {
                Button { muscles = [] } label: { Label(names, systemImage: "xmark").font(.subheadline.weight(.semibold)) }
                    .buttonStyle(.bordered).buttonBorderShape(.capsule).frame(minHeight: 44)
                    .accessibilityHint(language.text("Shows all muscles", "Ցուցադրում է բոլոր մկանները")).accessibilityIdentifier("chosen-muscle")
            }
        }
        .padding(.vertical, 4).growsDownward()
        .motion(Motion.enter, value: muscles)
    }
}
