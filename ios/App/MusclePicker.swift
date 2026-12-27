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
            BodyPicker(choice: muscle, values: muscle.map { trained.merging([$0: 2]) { $1 } } ?? trained, target: 2, selected: muscle, height: 210, language: language) { tapped in
                muscle = muscle == tapped ? nil : tapped
            }
            if let muscle {
                Button { self.muscle = nil } label: { Label(MuscleNames.name(muscle, language), systemImage: "xmark").font(.subheadline.weight(.semibold)) }
                    .buttonStyle(.bordered).buttonBorderShape(.capsule).frame(minHeight: 44)
                    .accessibilityHint(language.text("Shows all muscles", "Ցուցադրում է բոլոր մկանները")).accessibilityIdentifier("chosen-muscle")
            } else { MuscleHint(language: language) }
        }
        .padding(.vertical, 4)
        .motion(Motion.enter, value: muscle)
    }
}

/// One row with the chosen muscle. The body to tap opens below it and closes with a choice, so the list stays in view.
struct MuscleFilter: View {
    @Binding var muscle: String?
    let language: TrainingLanguage
    @State private var isOpen = false

    private var marked: [String: Double] { muscle.map { [$0: 2] } ?? [:] }

    var body: some View {
        if ProcessInfo.processInfo.environment["FILTER_ROWS"] != nil {
            row
            if isOpen { figure }
        } else {
            VStack(spacing: 12) { row; if isOpen { figure } }
                .motion(Motion.enter, value: isOpen).motion(Motion.enter, value: muscle)
        }
    }

    private var row: some View {
            HStack(spacing: 8) {
                Button { print("DBG toggle"); isOpen.toggle() } label: {
                    HStack(spacing: 14) {
                        BodyThumbnail(roles: marked, width: 56, language: language)
                        Text(muscle.map { MuscleNames.name($0, language) } ?? language.text("All muscles", "Բոլոր մկանները")).font(.body.weight(.semibold))
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.down").font(.footnote.bold()).foregroundStyle(Color.secondaryText)
                            .rotationEffect(.degrees(isOpen ? 180 : 0)).accessibilityHidden(true)
                    }.frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(isOpen ? language.text("Closes the body", "Փակում է մարմինը") : language.text("Opens the body to choose a muscle", "Բացում է մարմինը՝ մկան ընտրելու համար"))
                .accessibilityIdentifier("filter-muscle")
                if let muscle {
                    Button { self.muscle = nil } label: {
                        Image(systemName: "xmark.circle.fill").font(.title3).foregroundStyle(Color.secondaryText)
                            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).accessibilityLabel(MuscleNames.name(muscle, language))
                    .accessibilityHint(language.text("Shows all muscles", "Ցուցադրում է բոլոր մկանները")).accessibilityIdentifier("chosen-muscle")
                }
            }
    }
    private var figure: some View {
                BodyPicker(choice: muscle, values: marked, target: 2, selected: muscle, language: language) { tapped in
                    muscle = muscle == tapped ? nil : tapped
                    isOpen = false
                }
    }
}
