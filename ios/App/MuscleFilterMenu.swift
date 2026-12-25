import SwiftUI
import TrainingCore

/// Toolbar menu that limits an exercise list to one muscle.
struct MuscleFilterMenu: View {
    @Binding var muscle: String?
    let language: TrainingLanguage

    var body: some View {
        Menu {
            Picker(title, selection: $muscle) {
                Text(language.text("All muscles", "Բոլոր մկանները")).tag(String?.none)
                ForEach(MuscleNames.entries, id: \.0) { row in Text(language.text(row.1, row.2)).tag(Optional(row.0)) }
            }
        } label: {
            Label(title, systemImage: muscle == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
        }
        .accessibilityValue(muscle.map { MuscleNames.name($0, language) } ?? language.text("All muscles", "Բոլոր մկանները"))
        .accessibilityIdentifier("muscle-filter")
    }

    private var title: String { language.text("Filter by muscle", "Զտել ըստ մկանի") }
}

/// The body to tap for a muscle. The filter menu offers the same choice by name.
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
