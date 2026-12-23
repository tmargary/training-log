import SwiftUI
import TrainingCore

extension View {
    /// Standard options shown by swiping a list row to the left. Actions left out are not offered.
    ///
    /// Delete has no destructive role: the system would hide the row before a confirmation is answered.
    /// A full swipe never triggers an action, so nothing is deleted by one fast gesture.
    func rowActions(_ language: TrainingLanguage, edit: (() -> Void)? = nil, duplicate: (() -> Void)? = nil,
                    notes: (() -> Void)? = nil, delete: (() -> Void)? = nil) -> some View {
        swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if let delete {
                Button(language.text("Delete", "Ջնջել"), systemImage: "trash", action: delete).tint(.red)
            }
            if let edit {
                Button(language.text("Edit", "Խմբագրել"), systemImage: "pencil", action: edit).tint(.blue)
            }
            if let duplicate {
                Button(language.text("Repeat", "Կրկնել"), systemImage: "plus.square.on.square", action: duplicate).tint(.prominentFill)
            }
            if let notes {
                Button(language.text("Notes", "Նշումներ"), systemImage: "note.text", action: notes).tint(.indigo)
            }
        }
    }

    /// Asks before deleting a finished workout.
    func confirmsWorkoutDeletion(_ language: TrainingLanguage, isPresented: Binding<Bool>, delete: @escaping () -> Void) -> some View {
        confirmationDialog(language.text("Delete this workout?", "Ջնջե՞լ այս մարզումը"), isPresented: isPresented, titleVisibility: .visible) {
            Button(language.text("Delete workout", "Ջնջել մարզումը"), role: .destructive, action: delete)
                .accessibilityIdentifier("delete-workout-confirm")
        } message: {
            Text(language.text("Its sets and notes will be removed from your history.", "Մոտեցումներն ու նշումները կհեռացվեն պատմությունից։"))
        }
    }

    /// Edit, notes and delete for a finished workout in any list.
    func workoutRowActions(_ workout: WorkoutSession, store: WorkoutStore, language: TrainingLanguage) -> some View {
        modifier(WorkoutRowActions(store: store, workout: workout, language: language))
    }
}

@MainActor
private struct WorkoutRowActions: ViewModifier {
    @ObservedObject var store: WorkoutStore
    let workout: WorkoutSession
    let language: TrainingLanguage
    @State private var editing = false
    @State private var writingNotes = false
    @State private var deleting = false

    func body(content: Content) -> some View {
        content
            .rowActions(language, edit: { editing = true }, notes: { writingNotes = true }, delete: { deleting = true })
            .sheet(isPresented: $editing) {
                if let amendment = try? WorkoutAmendment(workout) {
                    WorkoutAmendmentView(store: store, amendment: amendment, language: language)
                }
            }
            .sheet(isPresented: $writingNotes) {
                NavigationStack {
                    WorkoutNoteEditor(store: store, workoutID: workout.id, language: language)
                        .toolbar { ToolbarItem(placement: .cancellationAction) {
                            Button(language.text("Cancel", "Չեղարկել")) { writingNotes = false }
                        } }
                }
            }
            .confirmsWorkoutDeletion(language, isPresented: $deleting) { store.delete(workout.id) }
    }
}
