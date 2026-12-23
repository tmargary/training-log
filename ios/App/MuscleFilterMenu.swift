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
