import SwiftUI
import TrainingCore

extension TrainingLanguage {
    /// The app language with the device's region, so numbers and dates match everywhere.
    var locale: Locale {
        var components = Locale.Components(locale: .current)
        components.languageComponents = Locale.Language.Components(identifier: rawValue)
        return Locale(components: components)
    }
}

/// Lays items out in a row, or in a column at accessibility text sizes where a row would clip.
struct AdaptiveRow<Content: View>: View {
    var alignment = VerticalAlignment.center
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(alignment: alignment, spacing: 12))
        layout { content }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension View {
    /// Presents a message and clears it when dismissed.
    func errorAlert(_ title: String, message: Binding<String?>) -> some View {
        alert(title, isPresented: Binding(get: { message.wrappedValue != nil }, set: { if !$0 { message.wrappedValue = nil } })) {
            Button("OK", role: .cancel) { message.wrappedValue = nil }
        } message: { Text(message.wrappedValue ?? "") }
    }
}

/// Searchable exercise list in a sheet with a cancel button.
struct ExercisePickerSheet: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    /// Also finds exercises that plans never use.
    var includesLibrary = true
    var replaced: ExerciseDefinition? = nil
    var suggestsNext = false
    let choose: (ExerciseDefinition) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            CatalogView(store: store, language: language, includesLibrary: includesLibrary, replaced: replaced, suggestsNext: suggestsNext) { exercise in
                UIApplication.shared.closeKeyboard()
                choose(exercise)
            }
                .toolbar { ToolbarItem(placement: .cancellationAction) {
                    Button(language.text("Cancel", "Չեղարկել")) { UIApplication.shared.closeKeyboard(); dismiss() }
                } }
        }
    }
}

/// Entry form for one set. `save` returns an error message, or nil after saving, which closes the sheet.
struct SetFormSheet: View {
    let title: String
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let index: Int
    var initial: WorkoutSet? = nil
    let language: TrainingLanguage
    let save: (Double?, Double, Int?, SetStyle, Double?) -> String?
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                SetEditor(language: language, measure: store.measure(of: exercise), timeUnit: store.timeUnit(of: exercise), index: index, initial: initial,
                          style: initial?.style ?? .standard) { weight, amount, rir, style, level in
                    error = save(weight, amount, rir, style, level)
                    if error == nil { dismiss() }
                    return error == nil
                }
                if let initial, initial.needsReview, let entry = initial.originalEntry {
                    LabeledContent(language.text("Original note", "Սկզբնական գրառում"), value: entry)
                }
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Չեղարկել")) { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}

/// Opens the search for the exercise that was really done, or should be done instead.
struct ChangeExerciseButton: View {
    let exercise: ExerciseDefinition
    let language: TrainingLanguage
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "arrow.left.arrow.right").font(.body.weight(.medium)).foregroundStyle(Color.brand)
                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(language.text("Change exercise: ", "Փոխել վարժությունը՝ ") + exercise.name(language))
        .accessibilityIdentifier("change-exercise")
    }
}

/// Picture and name above the sets of an exercise. Tapping it opens the exercise.
struct ExerciseHeader: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage

    var body: some View {
        NavigationLink { ExerciseDetailView(store: store, exercise: exercise, language: language) } label: {
            HStack(spacing: 12) {
                ExerciseThumbnail(name: store.picture(of: exercise.id), side: 44)
                Text(exercise.name(language)).font(.headline).foregroundStyle(Color.primary).multilineTextAlignment(.leading)
                DisclosureChevron()
            }.contentShape(Rectangle())
        }
        .buttonStyle(.plain).textCase(nil).padding(.bottom, 4)
        .accessibilityIdentifier("exercise-header")
    }
}

/// An exercise with its picture and some details that opens the exercise: technique, common mistakes and history.
/// It sets a destination instead of linking, because a list row with several tap targets cannot hold links.
struct ExerciseButton<Detail: View>: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage
    @Binding var destination: TrainingDestination?
    @ViewBuilder let detail: Detail

    var body: some View {
        Button { destination = .exercise(exercise) } label: {
            HStack(spacing: 12) {
                ExerciseThumbnail(name: store.picture(of: exercise.id), side: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name(language)).font(.subheadline.weight(.semibold)).foregroundStyle(Color.primary)
                    detail
                }.multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                DisclosureChevron()
            }.contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(language.text("Shows technique and history", "Ցուցադրում է տեխնիկան և պատմությունը"))
        .accessibilityIdentifier("open-exercise")
    }
}

/// Marks something that opens another page.
struct DisclosureChevron: View {
    var body: some View {
        Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Color.secondaryText).accessibilityHidden(true)
    }
}

/// A small button that shows whether its option is chosen.
struct ChoiceChip: View {
    let title: String
    let isSelected: Bool
    /// Takes all the width it is offered, for use in a grid.
    var fills = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(isSelected ? Color.white : .primary)
                .padding(.horizontal, 14).frame(maxWidth: fills ? .infinity : nil, minHeight: 44)
                .background(isSelected ? Color.prominentFill : Color.imageBackground, in: Capsule())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Label of a full-width button. A plain `Label` in a list takes the list's icon colour and column.
struct WideButtonLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage).accessibilityHidden(true)
            Text(title)
        }
        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
    }
}

extension PopoverOption {
    /// Reorder and remove choices shared by the live workout and the history editor.
    static func order(of exerciseID: UUID, in exercises: [WorkoutExercise], _ language: TrainingLanguage,
                      move: @escaping (Int) -> Void, remove: @escaping () -> Void) -> [PopoverOption] {
        [
            PopoverOption(id: "exercise-move-earlier", title: language.text("Move earlier", "Տեղափոխել առաջ"), symbol: "arrow.left",
                          isEnabled: exercises.first?.id != exerciseID) { move(-1) },
            PopoverOption(id: "exercise-move-later", title: language.text("Move later", "Տեղափոխել հետ"), symbol: "arrow.right",
                          isEnabled: exercises.last?.id != exerciseID) { move(1) },
            PopoverOption(id: "exercise-remove", title: language.text("Remove exercise", "Հեռացնել վարժությունը"), symbol: "trash", role: .destructive, action: remove)
        ]
    }
}

/// The ••• button beside an exercise. A popover opens at once, unlike the system's menu.
struct ExerciseOptionsButton: View {
    let name: String
    let language: TrainingLanguage
    let options: [PopoverOption]
    @State private var isOpen = false

    var body: some View {
        Button { isOpen = true } label: { ExerciseMenuLabel(name: name, language: language) }
            .buttonStyle(.borderless).options(options, isPresented: $isOpen)
    }
}

/// Icon-only menu button with a full-size touch target and a spoken name.
struct ExerciseMenuLabel: View {
    let name: String
    let language: TrainingLanguage

    var body: some View {
        Image(systemName: "ellipsis.circle").font(.title3)
            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            .accessibilityLabel(language.text("Options for ", "Ընտրանքներ՝ ") + name)
    }
}

extension View {
    /// Large title on the same line as the toolbar buttons, without the empty band above it.
    func compactLargeTitle() -> some View { toolbarTitleDisplayMode(.inlineLarge) }
}
